#!/usr/bin/env python3
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

root=Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='spectrum-questline-widget-') as temporary:
    directory=Path(temporary)
    shutil.copytree(root/'configs/spectrum-shell',directory/'configs/spectrum-shell')
    sound_component = directory/'configs/spectrum-shell/QuestlineSound.qml'
    sound_source = sound_component.read_text().replace('id: sounds', 'id: sounds\n    objectName: "test-questline-sounds"\n    property var events: []')
    sound_component.write_text(sound_source.replace('function play(event): void {', 'function play(event): void {\n        events = events.concat([event]);'))
    for name in ['questline-adapter','questline-action','questline-sync-control','spectrum-shell-tools','hotkey-adapter','spectrumdrop-adapter']:
        shutil.copy2(root/'tests/fixtures/questline-widget-backend.py',directory/name)
        (directory/name).chmod(0o755)
    shutil.copy2(root/'scripts/questline-widget-state',directory/'questline-widget-state')
    calendar = directory/'calendar-adapter'
    calendar.write_text('#!/usr/bin/env python3\nimport json,sys\nrequest=json.loads(sys.argv[2]); print(json.dumps(dict(ok=True,month=request.get("month"),available=False,calendars=[],events=[],errors=[],limited=False)))\n')
    calendar.chmod(0o755)
    sound = directory/'questline-sound'
    sound.write_text('#!/bin/sh\nexit 0\n')
    sound.chmod(0o755)
    catalog={'available':True,'installed':True,'actions_available':True,'sidequests_available':True,'chronicles_available':True,'treasury_fields_available':True,
      'campaigns':[{'id':'campaign-a','name':'Alpha','is_shared':False},{'id':'campaign-b','name':'Beta','is_shared':False},{'id':'shared','name':'Shared','is_shared':True}],
      'tasks':[{'id':'task-a','project_id':'campaign-a','title':'Task','description':'original task','priority':'Medium','campaign':'Alpha','completed':False}],
      'scrolls':[{'id':'scroll-a','project_id':'campaign-a','title':'Scroll','markdown_content':'original scroll','campaign':'Alpha'},
                 {'id':'shared-scroll','project_id':'shared','title':'Team notes','markdown_content':'Team decisions','campaign':'Shared'}],
      'steps':[{'id':'step-a','parent_task_id':'task-a','title':'Step','description':'original step','priority':'Medium','campaign':'Alpha','completed':False}],
      'sidequests':[{'id':'side-a','title':'Routine','frequency':'Daily','reward_xp':20,'completion_count':0,'daily_target':1}],
      'entries':[],'accounts':[],
      'lore':[{'id':'story','title':'The First Chapter','category':'World','description':'The complete story.'}],
      'class_quests':[{'id':'quest','title':'First Trial','status':'Active','unlock_level':10,'progress':2,'target':5}],
      'achievements':[{'id':'award','title':'Explorer','description':'Unlocked through exploration.','unlocked_at':'2026-12-06T00:00:00Z'}],
      'fellowship_invitations':[{'id':'letter','title':'Voyage','inviter':'Elena','role':'Companion'}],'companion_key':'b'*64,
      'shared_task_details':{'shared-task':{'assignees':['Ravi'],'stance':'Review','assigned_to_me':True},
                             'shared-complete':{'assignees':[],'stance':'Done','assigned_to_me':False}},
      'shared_projects':[{'id':'shared','title':'Shared','owner_username':'Elena','description':'An expedition together.',
                          'role':'Companion','open_tasks':1,'completed_tasks':1,'scroll_count':1,
                          'members':[{'name':'Ravi','role':'editor'}]}]}
    catalog['search_tasks']=catalog['tasks']+[
      {'id':'shared-task','project_id':'shared','title':'Team quest','campaign':'Shared','completed':False},
      {'id':'shared-complete','project_id':'shared','title':'Finished quest','campaign':'Shared','completed':True}]
    (directory/'catalog.json').write_text(json.dumps(catalog))
    source=(root/'tests/qml/QuestlineWorkspaceTests.qml').read_text().replace('../../configs/','configs/')
    only=os.environ.get('SPECTRUM_QUESTLINE_ONLY')
    if only: source=re.sub(r'function test_(?!(?:'+only+r')\b)(?!.*_data\()','function skip_',source)
    (directory/'Test.qml').write_text(source)
    panel=directory/'configs/spectrum-shell/UtilityPanel.qml'
    source=panel.read_text().replace('PanelWindow {','FloatingWindow {\n    implicitWidth:%s;implicitHeight:%s' % tuple(os.environ.get('SPECTRUM_QUESTLINE_SIZE','1280x900').split('x')),1)
    for line in ['    WlrLayershell.keyboardFocus: panelFocus.mode\n','    exclusionMode: ExclusionMode.Ignore\n','    WlrLayershell.layer: WlrLayer.Top\n','    WlrLayershell.namespace: "spectrum-widget-utilitypanel"\n','    anchors { top: true; bottom: true; left: true; right: true }\n']:
        source=source.replace(line,'',1)
    source=source.replace('    WlrLayershell.layer: choosingFile ? WlrLayer.Bottom : WlrLayer.Top\n','',1)
    panel.write_text(source)
    calculator=directory/'configs/spectrum-shell/CalculatorPanel.qml'
    source=calculator.read_text().replace('PanelWindow {','FloatingWindow {\n    implicitWidth:1280;implicitHeight:900',1)
    for line in ['    WlrLayershell.keyboardFocus: panelFocus.mode\n','    exclusionMode: ExclusionMode.Ignore\n','    WlrLayershell.layer: WlrLayer.Top\n','    WlrLayershell.namespace: "spectrum-widget-calculator"\n','    anchors { top: true; bottom: true; left: true; right: true }\n']:
        source=source.replace(line,'',1)
    calculator.write_text(source)
    dashboard=directory/'configs/spectrum-shell/Dashboard.qml'
    source=dashboard.read_text().replace('PanelWindow {','FloatingWindow {\n    implicitWidth:800;implicitHeight:1000',1)
    for line in ['    WlrLayershell.keyboardFocus: panelFocus.mode\n','    exclusionMode: ExclusionMode.Ignore\n','    WlrLayershell.layer: WlrLayer.Top\n','    WlrLayershell.namespace: "spectrum-widget-dashboard"\n','    anchors { top: true; bottom: true; left: true; right: true }\n']:
        source=source.replace(line,'',1)
    dashboard.write_text(source)
    runtime=directory/'runtime';runtime.mkdir(mode=0o700)
    width,height=map(int,os.environ.get('SPECTRUM_QUESTLINE_SIZE','800x800').split('x'))
    (directory/'screen.json').write_text(json.dumps({'screens':[{'name':'test','x':0,'y':0,'width':width,'height':height,'logicalDpi':96,'logicalBaseDpi':96,'dpr':1}]}))
    environment=dict(os.environ,QT_QPA_PLATFORM='offscreen:configfile='+str(directory/'screen.json'),QT_QUICK_BACKEND='software',XDG_RUNTIME_DIR=str(runtime),XDG_STATE_HOME=str(directory/'state'),SPECTRUM_QUESTLINE_TEST_DIR=str(directory))
    result=subprocess.run(['qs','--path',str(directory/'Test.qml'),'--no-color'],env=environment,capture_output=True,text=True,timeout=180)
    output=result.stdout+result.stderr
    print(output,end='')
    if "qsTranslate(): second argument" in output:
        raise SystemExit("Questline emitted an invalid translation binding")
    if result.returncode or not re.search(r'Questline workspace: \d+ passed 0 failed',output):raise SystemExit(1)
    if only:
        print((directory/'actions.jsonl').read_text() if (directory/'actions.jsonl').exists() else '')
        raise SystemExit(0)
    payloads=[json.loads(line) for line in (directory/'actions.jsonl').read_text().splitlines()]
    creates=[p for p in payloads if p['action']=='create_scroll' and not p['title'].startswith('Quick note')]
    assert len(creates)==1,payloads
    assert not any(p['action']=='create_entry' for p in payloads),payloads
    invites = [p for p in payloads if p['action'] == 'invite_campaign']
    assert invites == [{'action':'invite_campaign','project_id':'campaign-b',
                        'companion_key':'a'*64,'role':'Companion','profile_key':'invite-fixture:'}], invites

    savings=[p for p in payloads if p['action']=='update_account']
    assert len(savings)==1,payloads
    assert savings[0]['id']=='investment' and savings[0]['name']=='My investment' and savings[0]['version']==1 and savings[0]['savings_status']=='Available'
    assert savings[0]['interest_rate']=='1.50' and savings[0]['interest_period']=='Monthly'

    managed=[{key:value for key,value in p.items() if key not in ('action','profile_key')} | {'action':p['action']} for p in payloads
             if p['action'] in ('create_character','create_campaign','archive_campaign','delete_campaign','create_account','delete_account','choose_specialization')]
    expected=[{'action':'create_character','name':'Tester','class':'Code Warlock'},
              {'action':'create_campaign','name':'New trail','description':''},
              {'action':'delete_campaign','project_id':'old'},
              {'action':'create_account','name':'Cash box','kind':'Spending','project_id':'campaign-a'},
              {'action':'delete_account','id':'bank'},
              {'action':'choose_specialization','specialization':'Bug Hunter'}]
    team=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads
          if p['action'] in ('refresh_fellowship','accept_invitation','decline_invitation','remove_member','assign_task','set_stance')]
    assert team==[{'action':'refresh_fellowship'},{'action':'decline_invitation','invitation_id':'letter'},{'action':'accept_invitation','invitation_id':'letter'},
                  {'action':'remove_member','project_id':'shared','identity':'key-ravi'},
                  {'action':'set_stance','id':'shared-task','stance':'Blocked'},
                  {'action':'assign_task','id':'shared-task','identity':'key-elena','assigned':True}],team
    assert [p['action'] for p in payloads].count('refresh_realm')==2
    teamwork=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'] in ('set_blocker','move_task','set_task_cost','record_task_cost','add_comment','edit_comment',
        'delete_comment','post_message','react_to_message','seal_scroll','set_chronicle_visibility','create_from_template','export_campaign','export_treasury','import_campaign')]
    assert teamwork==[{'action':'export_campaign','project_id':'campaign-a'},{'action':'create_from_template','template_id':'launch'},{'action':'import_campaign','path':'/tmp/trip.json'},
        {'action':'export_treasury','project_id':'campaign-a'},
        {'action':'post_message','project_id':'shared','content':'Hi @Elena'},{'action':'react_to_message','project_id':'shared','id':'m2','emoji':'🔥'},
        {'action':'seal_scroll','id':'shared-scroll','sealed':True},{'action':'set_chronicle_visibility','id':'log','visible':False},
        {'action':'set_blocker','id':'task-a','blocker_id':'task-c','blocked':True},{'action':'set_blocker','id':'task-a','blocker_id':'task-b','blocked':False},
        {'action':'move_task','id':'step-a','parent_id':''},
        {'action':'set_task_cost','id':'task-a','estimated_minor':1500,'actual_minor':1250,'billable_minor':None,'payment_status':'NotBillable'},
        {'action':'record_task_cost','id':'task-a'},
        {'action':'edit_comment','id':'shared-task','comment_id':'c1','content':'Almost'},{'action':'delete_comment','id':'shared-task','comment_id':'c1'},
        {'action':'add_comment','id':'shared-task','content':'Ready'}],teamwork
    honored=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'] in ('write_reflection','equip_title')]
    assert honored==[{'action':'write_reflection','what_went_well':'Good day','what_can_improve':''},
                     {'action':'equip_title','id':'focused'},{'action':'equip_title','id':''}],honored
    reached=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'].endswith('_milestone')]
    assert reached==[{'action':'complete_milestone','id':'m-first'},
                     {'action':'add_milestone','project_id':'campaign-a','template_id':'avatar_of_completion'},
                     {'action':'delete_milestone','id':'m-realm'}],reached
    mapped=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'].endswith(('_map','_branch','_branches'))]
    assert mapped==[{'action':'update_branch','id':'design','title':'Look'},
                    {'action':'update_branch','id':'design','mark':'failed'},
                    {'action':'create_branch','map_id':'plan','parent_id':'design','title':'Poster'},
                    {'action':'update_branch','id':'design','color':8},
                    {'action':'move_branch','id':'design','delta':1},
                    {'action':'delete_branch','id':'design'},
                    {'action':'create_map','project_id':'campaign-a','name':'Second'}],mapped
    planned=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'] in ('set_budget','create_category','set_currency')]
    assert planned==[{'action':'set_budget','project_id':'campaign-a','amount_minor':125050},
                     {'action':'set_budget','project_id':'campaign-a','category_id':'food','amount_minor':0},
                     {'action':'create_category','project_id':'campaign-a','name':'Lottery','entry_type':'Income'},
                     {'action':'set_currency','project_id':'campaign-a','currency':'MXN'}],planned
    filed=[{key:value for key,value in p.items() if key!='profile_key'} for p in payloads if p['action'].endswith('_folder') or p['action']=='move_scroll']
    assert filed==[{'action':'create_folder','name':'Maps','parent_id':'outer','project_id':'campaign-a'},
                   {'action':'update_folder','id':'inner','name':'Later','parent_id':''},
                   {'action':'delete_folder','id':'inner'},
                   {'action':'move_scroll','id':'scroll-a','project_id':'campaign-a','folder_id':'inner'}],filed
    shared=[p for p in payloads if p['action']=='update_scroll' and p['id']=='shared-scroll']
    assert shared and shared[0]['base_title']=='Team notes' and shared[0]['base_content']=='Team decisions' and shared[0]['content']=='Team decisions, revised',shared
    order=lambda item: json.dumps(item,sort_keys=True)
    assert sorted(managed,key=order)==sorted(expected,key=order),managed
    state=json.loads((directory/'state/spectrumos/questline-widget.json').read_text())
    assert state['version']==1 and state['views']
    print('Verified one scroll creation, no incomplete treasury entries, and durable workspace state.')

    probe = """import QtQuick
import Quickshell
import "configs/spectrum-shell" as Shell
Scope {
    Shell.QuestlineWorkspace { id: store; backendDir: Quickshell.env("SPECTRUM_QUESTLINE_TEST_DIR") }
    Timer { interval:200; running:store.ready; onTriggered: {
        console.log("Restart restored:",JSON.stringify(store.snapshot())); Qt.quit();
    } }
}
"""
    (directory/'Restart.qml').write_text(probe)
    restored=subprocess.run(['qs','--path',str(directory/'Restart.qml'),'--no-color'],env=environment,capture_output=True,text=True,timeout=10)
    output=restored.stdout+restored.stderr
    match=re.search(r'Restart restored: (\{.*\})',output)
    assert restored.returncode==0 and match,output
    state=json.loads(match.group(1))
    assert state['activeTab']=='Tasks' and state['views']['Tasks']['stepSelected']['id']=='step-a'
    assert state['views']['Tasks']['title']=='Step work in progress'
    assert state['views']['Treasury']['amount']=='12.'
    print('Fresh process restored the active task/step editor and the unfinished treasury draft.')
