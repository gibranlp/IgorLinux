#!/usr/bin/env python3
import json
import os
from pathlib import Path
import runpy
import sqlite3
import subprocess
import sys
import tempfile
import uuid
from datetime import date, datetime, timedelta, timezone

ROOT=Path(__file__).resolve().parents[1]
if '--session' not in sys.argv:
    with tempfile.TemporaryDirectory(prefix='spectrum-calendar-eds-') as temporary:
        base=Path(temporary)
        environment=dict(os.environ,GSETTINGS_BACKEND='memory',TZ='America/Cancun')
        for key,name in [('XDG_CONFIG_HOME','config'),('XDG_DATA_HOME','data'),('XDG_CACHE_HOME','cache'),('XDG_RUNTIME_DIR','runtime'),
                         ('XDG_STATE_HOME','state'),('QUESTLINE_STORAGE_DIR','questline')]:
            folder=base/name;folder.mkdir(mode=0o700);environment[key]=str(folder)
        environment.pop('DBUS_SESSION_BUS_ADDRESS',None)
        result=subprocess.run(['dbus-run-session','--',sys.executable,__file__,'--session'],env=environment,capture_output=True,text=True,timeout=40)
        print(result.stdout+result.stderr)
        raise SystemExit(result.returncode)

api=runpy.run_path(str(ROOT/'scripts/calendar-adapter'))
ECal,EDataServer,ICal,_,GLib=api['libraries']()
registry=EDataServer.SourceRegistry.new_sync(None)
source=EDataServer.Source.new_with_uid('spectrum-calendar-fixture',None)
source.set_parent('local-stub');source.set_display_name('Spectrum calendar fixture');source.set_enabled(True)
extension=source.get_extension(EDataServer.SOURCE_EXTENSION_CALENDAR)
extension.set_backend_name('local');extension.set_color('#88aaee');extension.set_selected(True)
assert registry.commit_source_sync(source,None)
client=ECal.Client.connect_sync(source,ECal.ClientSourceType.EVENTS,2,None)

def component(text):return ICal.Component.new_from_string(text.replace('\n','\r\n'))

master=component('''BEGIN:VEVENT
UID:recurring-fixture
DTSTART:20261124T140000Z
DTEND:20261124T150000Z
RRULE:FREQ=DAILY;COUNT=3
EXDATE:20261126T140000Z
SUMMARY:Recurring fixture
END:VEVENT
''')
assert client.create_object_sync(master,ECal.OperationFlags.NONE,None)[0]
changed=component('''BEGIN:VEVENT
UID:recurring-fixture
RECURRENCE-ID:20261125T140000Z
DTSTART:20261125T160000Z
DTEND:20261125T170000Z
SUMMARY:Moved fixture
END:VEVENT
''')
assert client.modify_object_sync(changed,ECal.ObjModType.THIS,ECal.OperationFlags.NONE,None)
all_day=component('''BEGIN:VEVENT
UID:all-day-fixture
DTSTART;VALUE=DATE:20261120
DTEND;VALUE=DATE:20261122
SUMMARY:All-day fixture
END:VEVENT
''')
assert client.create_object_sync(all_day,ECal.OperationFlags.NONE,None)[0]
before=sorted(c.as_ical_string() for c in client.get_object_list_sync('#t',None)[1])
result=api['snapshot'](dict(month='2026-11'))
assert result['available'],result
assert not result['errors'],result['errors']
rows=[r for r in result['events'] if r['source_uid']=='spectrum-calendar-fixture']
recurring=[r for r in rows if r['uid']=='recurring-fixture']
assert [(r['date'],r['start_text']) for r in recurring]==[('2026-11-24','09:00'),('2026-11-25','11:00')],recurring
assert [r['date'] for r in rows if r['uid']=='all-day-fixture']==['2026-11-20','2026-11-21'],rows
assert all(r['all_day'] for r in rows if r['uid']=='all-day-fixture')
opened=api['worker']('open',recurring[1])
assert 'comp-uid=recurring-fixture' in opened['uri'] and 'comp-rid=' in opened['uri'],opened
sources=api['list_sources']()
api['select_source']('spectrum-calendar-fixture',False,sources)
hidden=api['snapshot'](dict(month='2026-11'))
assert not any(r['source_uid']=='spectrum-calendar-fixture' for r in hidden['events'])
assert source.get_extension(EDataServer.SOURCE_EXTENSION_CALENDAR).get_selected()
after=sorted(c.as_ical_string() for c in client.get_object_list_sync('#t',None)[1])
assert before==after
request=dict(source_uid='spectrum-calendar-fixture', date='2026-11-30', title='Created, in EDS',
             location='Room 4', notes='Agenda\nBring notes', all_day=False, start='14:30', end='15:15')
assert api['worker']('create',request)['created']
assert api['worker']('create',dict(request,title='All-day creation',all_day=True))['created']
created=[r for r in api['read_events'](request['source_uid'],'2026-11')['events'] if r['date']==request['date']]
assert [(r['title'],r['all_day']) for r in sorted(created,key=lambda r:r['title'])]==[
    ('All-day creation',True),('Created, in EDS',False)],created
timed=next(r for r in created if not r['all_day'])
assert (timed['start_text'],timed['end_text'],timed['location'])==('14:30','15:15','Room 4'),timed
assert client.get_object_sync(timed['uid'],None,None)[1].get_description()==request['notes']
try:
    api['worker']('create',dict(request,end='14:00'))
except ValueError as error:
    assert str(error)=='invalid_event_time',error
else:
    raise AssertionError('Expected reversed times to be rejected')
print('Timed and all-day creation verified against Evolution Data Server.')
obj=client.get_object_sync(timed['uid'],None,None)[1]
obj.add_property(ICal.Property.new_categories('Project'))
assert client.modify_object_sync(obj,ECal.ObjModType.THIS,ECal.OperationFlags.NONE,None)
editor=api['worker']('edit',timed)['editor']
assert editor['notes']==request['notes'] and editor['start']=='14:30',editor
assert api['worker']('update',dict(editor,title='Updated in EDS',end='15:30'))['updated']
obj=client.get_object_sync(timed['uid'],None,None)[1]
assert obj.get_summary()=='Updated in EDS' and obj.get_description()==request['notes']
assert obj.get_first_property(ICal.PropertyKind.CATEGORIES_PROPERTY).get_categories()=='Project'
edited=api['worker']('edit',timed)['editor']
assert edited['end']=='15:30',edited
try:
    api['worker']('update',dict(editor,title='Stale edit'))
except ValueError as error:
    assert str(error)=='event_changed',error
else:
    raise AssertionError('Expected a stale event revision to be rejected')
assert 'uri' in api['worker']('edit',recurring[1])
print('Editing, preservation of existing properties, and stale edit rejection verified.')
repeat = dict(request, date='2026-11-02', title='Every third day', repeat='DAILY', interval=3)
assert api['worker']('create', repeat)['created']
occurrences = [row for row in api['read_events'](request['source_uid'], '2026-11')['events']
               if row['title'] == repeat['title']]
assert [(row['date'], row['start_text']) for row in occurrences][:3] == [
    ('2026-11-02', '14:30'), ('2026-11-05', '14:30'), ('2026-11-08', '14:30')], occurrences
assert len({row['uid'] for row in occurrences}) == 1
print('Custom recurrence verified against Evolution Data Server.')

bridge=runpy.run_path(str(ROOT/'scripts/calendar-questline-sync'))
binary=os.environ.get('QUESTLINE_TEST_BINARY','/usr/bin/questline')
os.environ['SPECTRUM_QUESTLINE_BINARY']=binary
task_db=Path(os.environ['QUESTLINE_STORAGE_DIR'])/'questline.db'
task_db.touch()
subprocess.run([binary,'shell-action','{"action":"status"}'],capture_output=True,timeout=20)
user,project=str(uuid.uuid4()),str(uuid.uuid4())
stamp=datetime.now(timezone.utc).isoformat()
with sqlite3.connect(task_db) as db:
    db.execute('INSERT INTO users (id,username,class,level,xp,created_at) VALUES (?,?,?,?,?,?)',
               (user,'Calendar Test','Task Paladin',1,0,stamp))
    db.execute('INSERT INTO projects (id,name,created_at,updated_at,archived,completed,is_shared) VALUES (?,?,?,?,0,0,0)',
               (project,'Calendar project',stamp,stamp))
    profile=runpy.run_path(str(ROOT/'scripts/questline-adapter'))['profile_key'](db)
source_uid=request['source_uid']
day=datetime.now(api['local_zone']()).date()+timedelta(days=2)
native=bridge['task_action'](profile,action='create_task',project_id=project,due_date=day.isoformat(),
                             title='Weekly from Questline',recurrence='Weekly')['id']
assert api['create_event'](dict(request,date=day.isoformat(),title='Every third day from Evolution',
                                repeat='DAILY',interval=3))['created']
bridge['set_link'](dict(profile=profile,calendar=source_uid,project=project,enabled=True),api['calendar_client'])
bridge['synchronize']()
bridge['synchronize']()
state=bridge['link_state'](profile)
assert state['links'][0]['status']=='',state
exported=next(pair for pair in state['pairs'] if pair['task']==native)
export=client.get_object_sync(exported['event'],None,None)[1]
assert export.get_summary()=='Weekly from Questline' and export.get_dtstart().is_date()
assert export.get_first_property(ICal.PropertyKind.RRULE_PROPERTY).get_rrule().get_freq()==ICal.RecurrenceFrequency.WEEKLY_RECURRENCE
with sqlite3.connect(task_db) as db:
    imported=db.execute('SELECT id, recurrence FROM tasks WHERE title=? AND NOT completed',('Every third day from Evolution',)).fetchall()
assert len(imported)==1 and imported[0][1]=='Daily',imported
bridge['task_action'](profile,action='complete_task',id=imported[0][0])
bridge['synchronize']()
with sqlite3.connect(task_db) as db:
    active=db.execute('SELECT recurrence,substr(due_date,1,10) FROM tasks WHERE title=? AND NOT completed',('Every third day from Evolution',)).fetchall()
assert active==[('Daily',(day+timedelta(days=3)).isoformat())],active
linked=bridge['link_state'](profile)
assert {pair['event'] for pair in linked['pairs']}=={pair['event'] for pair in state['pairs']},linked
bridge['set_link'](dict(profile=profile,calendar=source_uid,project=project,enabled=False),api['calendar_client'])
assert bridge['link_state'](profile)==dict(links=[],pairs=[])
print('Linked calendar and Questline exchange, recurring task rollover, and retry deduplication verified.')
print(json.dumps(dict(eds_fixture=True,recurrence_exception=True,exdate=True,all_day_exclusive_end=True,source_selection=True,event_uri=True,calendar_objects_unchanged=True)))
