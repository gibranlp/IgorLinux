import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
BINARY=Path(os.environ.get('QUESTLINE_TEST_BINARY','/usr/bin/questline'))


class QuestlineManagementTests(unittest.TestCase):
    def setUp(self):
        temporary=tempfile.TemporaryDirectory(prefix='questline-management-test-')
        self.addCleanup(temporary.cleanup)
        home=Path(temporary.name)
        self.env={key:value for key,value in os.environ.items() if key not in ('WAYLAND_DISPLAY','DISPLAY','DBUS_SESSION_BUS_ADDRESS')}
        self.env.update(HOME=str(home),QUESTLINE_STORAGE_DIR=str(home/'questline'),XDG_STATE_HOME=str(home/'state'),
                        XDG_CONFIG_HOME=str(home/'config'),XDG_DATA_HOME=str(home/'data'),SPECTRUM_QUESTLINE_BINARY=str(BINARY))

    def snapshot(self):
        result=subprocess.run([sys.executable,ROOT/'scripts/questline-adapter','--json'],env=self.env,capture_output=True,text=True,timeout=20)
        self.assertEqual(result.returncode,0,result.stderr)
        return json.loads(result.stdout)

    def action(self,**request):
        snapshot=self.snapshot()
        if snapshot.get('profile_key'):
            request['profile_key']=snapshot['profile_key']
        result=subprocess.run([sys.executable,ROOT/'scripts/questline-action',json.dumps(request)],env=self.env,capture_output=True,text=True,timeout=20)
        reply=json.loads(result.stdout)
        self.assertNotIn('error',reply)
        return reply

    def test_a_new_profile_is_fully_managed_from_the_widget(self):
        empty=self.snapshot()
        if not empty.get('profile_management') and 'QUESTLINE_TEST_BINARY' not in os.environ:
            self.skipTest('the Questline engine does not manage profiles')
        self.assertTrue(empty['needs_onboarding'])
        self.assertEqual(len(empty['classes']),6)
        self.assertTrue(all(item['name'] and item['description'] and item['passive'] for item in empty['classes']))

        self.action(action='create_character',name='Widget Test',**{'class':'Task Paladin'})
        created=self.snapshot()
        self.assertTrue(created['available'])
        self.assertFalse(created['needs_onboarding'])
        self.assertEqual(created['archived_campaigns'],[])

        campaign=self.action(action='create_campaign',name='First trail',description='Notes')['campaign_id']
        self.assertEqual([(item['name'],item['description']) for item in self.snapshot()['campaigns'] if item['id']==campaign],[('First trail','Notes')])
        self.action(action='create_task',project_id=campaign,title='Quest',description='',priority='Medium')
        self.action(action='create_scroll',project_id=campaign,title='Scroll',content='Text')

        fuel=self.action(action='create_category',project_id=campaign,name='Fuel',entry_type='Expense')['category_id']
        self.action(action='set_budget',project_id=campaign,category_id=fuel,amount_minor=5000)
        self.action(action='set_budget',project_id=campaign,amount_minor=90000)
        self.action(action='set_currency',project_id=campaign,currency='MXN')
        self.action(action='create_entry',project_id=campaign,title='Trip',amount_minor=700,entry_type='Expense',category_id=fuel,status='Paid')
        money=self.snapshot()
        self.assertIn('MXN',money['currencies'])
        self.assertEqual(money['budgets'][campaign],{'budget_minor':90000,'currency_code':'MXN'})
        self.assertEqual([(item['budget_minor'],item['spent_minor']) for item in money['categories'] if item['id']==fuel],[(5000,700)])

        self.action(action='write_reflection',what_went_well='Started',what_can_improve='')
        journey=self.snapshot()
        self.assertTrue(journey['hero_journey'])
        self.assertEqual(len(journey['daily_adventures']),5)
        self.assertEqual(journey['reflections'],[dict(id=journey['today'],title=journey['today'],what_went_well='Started',what_can_improve='')])
        self.assertEqual(len(journey['relics']),5)
        self.assertEqual([item['name'] for item in journey['titles'] if item['id'].startswith('class_capstone_')],['Avatar of Completion'])
        self.assertEqual(journey['hero']['legend'],'')

        self.assertEqual(journey['chapter']['id'],'chapter_one')
        self.assertIn(('Daily Reflection Logged',25),[(item['type'],item['xp']) for item in journey['history']])
        self.assertTrue(all(item['day'] and item['time'] for item in journey['history']))
        self.assertGreaterEqual(journey['week_xp'],25)
        self.assertEqual(journey['realm'],[])

        milestone=self.action(action='add_milestone',project_id=campaign,template_id='chronicle_keeper')['milestone_id']
        goals=self.snapshot()
        self.assertEqual(len(goals['milestone_templates']),9)
        self.assertEqual([(item['name'],item['completed'],item['campaign']) for item in goals['milestones'] if item['id']==milestone],[('Chronicle Keeper',0,'First trail')])
        progress=goals['milestone_progress'][campaign]
        self.assertEqual({kind:progress[kind] for kind in ('age_days','tasks','scrolls','chronicles','active_days')},dict(age_days=0,tasks=0,scrolls=1,chronicles=0,active_days=1))
        self.assertTrue({item['kind'] for template in goals['milestone_templates'] for item in template['requirements']}<=set(progress))
        self.action(action='delete_milestone',id=milestone)
        self.assertNotIn(milestone,[item['id'] for item in self.snapshot()['milestones']])

        chart=self.action(action='create_map',project_id=campaign,name='Plan')['map_id']
        root=next(item for item in self.snapshot()['branches'] if item['map_id']==chart)
        branch=self.action(action='create_branch',map_id=chart,parent_id=root['id'],title='First')['branch_id']
        self.action(action='update_branch',id=branch,color=8)
        drawn=self.snapshot()
        self.assertTrue(drawn['campaign_atlas'])
        self.assertIn({'id':chart,'project_id':campaign,'name':'Plan'},drawn['maps'])
        self.assertEqual([(item['parent_id'],item['title'],item['color'],item['campaign']) for item in drawn['branches'] if item['id']==branch],[(root['id'],'First',8,'First trail')])
        files=self.action(action='export_map',id=chart)['files']
        self.assertEqual(len(files),4)
        self.assertTrue(all(Path(name).is_file() and name.startswith(self.env['HOME']) for name in files))

        folder=self.action(action='create_folder',project_id=campaign,name='Maps',parent_id='')['folder_id']
        scroll=next(item for item in self.snapshot()['scrolls'] if item['project_id']==campaign)
        self.assertEqual(scroll['folder_id'],'')
        self.action(action='move_scroll',id=scroll['id'],project_id=campaign,folder_id=folder)
        filed=self.snapshot()
        self.assertEqual([item['folder_id'] for item in filed['scrolls'] if item['id']==scroll['id']],[folder])
        self.assertIn({'id':folder,'project_id':campaign,'name':'Maps','parent_id':''},filed['folders'])

        self.action(action='create_account',project_id=campaign,name='Cash box',kind='Cash')
        account=next(item for item in self.snapshot()['accounts'] if item['name']=='Cash box')
        self.action(action='update_account',id=account['id'],version=account['version'],name='Reserve',kind='Savings',
                    savings_status='Invested',interest_rate='3.50',interest_period='Annual')
        account=next(item for item in self.snapshot()['accounts'] if item['id']==account['id'])
        self.assertEqual((account['name'],account['kind'],account['interest_rate_bps']),('Reserve','Savings',350))
        self.action(action='delete_account',id=account['id'])
        self.assertNotIn('Reserve',[item['name'] for item in self.snapshot()['accounts']])

        self.action(action='archive_campaign',project_id=campaign)
        archived=self.snapshot()
        self.assertNotIn(campaign,[item['id'] for item in archived['campaigns']])
        self.assertEqual([(item['id'],item['task_count'],item['scroll_count']) for item in archived['archived_campaigns']],[(campaign,1,1)])
        self.assertEqual(self.action(action='restore_campaign',project_id=campaign)['campaign_id'],campaign)
        self.assertEqual(self.snapshot()['archived_campaigns'],[])
        self.action(action='complete_campaign',project_id=campaign)
        self.action(action='delete_campaign',project_id=campaign)
        final=self.snapshot()
        self.assertNotIn(campaign,[item['id'] for item in final['campaigns']+final['archived_campaigns']+final['scrolls']]+[item.get('project_id') for item in final['tasks']])


if __name__=='__main__':
    unittest.main()
