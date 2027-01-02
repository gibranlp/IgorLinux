import QtQuick
import QtTest
import Quickshell
import "../../configs/spectrum-shell" as Shell
Scope {
    id: testScope
    property bool calculatorKeyboard: true
    Shell.QuestlineWorkspace { id: workspace; backendDir: Quickshell.env("SPECTRUM_QUESTLINE_TEST_DIR") }
    Shell.UtilityPanel {
        id: panel
        keyboardEnabled: !companion.paired || !testScope.calculatorKeyboard
        onKeyboardRequested: testScope.calculatorKeyboard = false
        calculatorCompanion: companion.paired
        companionWidth: companion.panelWidth
        companionHeight: companion.panelHeight
        questlineWorkspace: workspace
        breakState: ({settings:{enabled:false,eye_minutes:20,movement_minutes:50,pause_focus:true},ready:true,busy:false,status:"Off",error:"",eyeElapsed:0,movementElapsed:0,minutesLeft:function(){return "";}})
        backendDir: Quickshell.env("SPECTRUM_QUESTLINE_TEST_DIR")
        focusState: ({phase:"idle"})
        theme: ({panelLeftInset:52,barPosition:"top",barStyle:"full",animationsEnabled:false,widgetBounceEnabled:false,gamingActive:false,fontSize:12,fontFamily:"monospace",colors:{background:"#111111",surface:"#222222",surface_alt:"#333333",foreground:"#eeeeee",muted:"#aaaaaa",accent:"#66ccee",accent_alt:"#eecc66",error:"#ff6666"}})
    }
    Shell.Dashboard {
        id: dashboard
        backendDir: panel.backendDir
        targetScreen: Quickshell.screens[0]
        theme: panel.theme
        weather: ({icon:"☀",temperature:"28°",location:"Cancun"})
        media: ({available:false})
        questline: panel.questline
        questlineLoaded: panel.questlineLoaded
        onRefreshDueDates: panel.refreshQuestline()
        onDueItemRequested: (taskId,stepId) => { dashboard.expanded=false;panel.openQuestlineDueItem(taskId,stepId); }
    }
    Shell.CalculatorPanel {
        id: companion
        keyboardEnabled: !paired || testScope.calculatorKeyboard
        onKeyboardRequested: testScope.calculatorKeyboard = true
        theme: panel.theme
        backendDir: panel.backendDir
        leftInset: panel.panelLeftInset
        topInset: panel.topInset
        paired: expanded && panel.expanded && panel.page === "questline"
    }
    TestCase {
        name: "QuestlineWorkspace"
        when: true
        onCompletedChanged: if (completed) { console.log("Questline workspace:",qtest_results.passCount,"passed",qtest_results.failCount,"failed"); Qt.quit(); }
        function field(name) {
            const direct=findChild(panel,"questline-"+name);
            if(direct) return direct;
            function visual(item) {
                if(!item) return null;
                if(item.objectName==="questline-"+name) return item;
                for(const child of item.children || []) {const found=visual(child);if(found)return found;}
                return null;
            }
            return visual(panel.contentItem);
        }
        function test_first_use_restores_a_profile_inside_the_widget() {
            panel.open("questline");
            tryVerify(()=>panel.questlineLoaded && workspace.ready);
            wait(300);
            const loaded=panel.questline;
            panel.questline={available:false,installed:true,needs_onboarding:true};
            tryVerify(()=>!!findChild(panel,"questline-setup") || !!field("setup"));
            const setup=findChild(panel,"questline-setup") || field("setup");
            verify(setup.setup);
            verify(field("sync-transfer-input").visible);
            verify(!field("sync-controls").visible);
            setup.choosingFile=true;
            verify(panel.choosingFile);
            setup.choosingFile=false;
            verify(!panel.choosingFile);
            setup.profileRestored();
            compare(panel.questlineTab,"Sync");
            panel.questline=loaded;
            panel.restoreQuestline("Overview");
            tryVerify(()=>!setup.active);
        }
        function init() {
            failOnWarning(/.*qsTranslate.*second argument.*/);
            tryCompare(workspace,"ready",true,3000);
            tryCompare(workspace,"busy",false,3000);
            companion.expanded=false;
            dashboard.expanded=false;
            panel.expanded=false;
            panel.page="shortcuts";
            panel.questlineCampaignId="";panel.questlineTreasuryCampaignId="";panel.questlineScrollProjectId="";
            workspace.views=({});workspace.drafts=({});workspace.activeTab="Overview";workspace.selectedProjectId="";
            panel.open("questline");
            tryCompare(panel,"questlineLoaded",true,3000);
            wait(300);
        }
        function test_empty_task_steps_release_space_to_description_preview() {
            panel.switchQuestlineTab("Tasks");
            panel.selectQuestlineTaskProject("campaign-a");
            panel.questlineSelected=panel.questline.tasks.find(task=>task.id==="task-a");
            panel.questlineEditing=false;
            const steps=field("task-steps-preview");
            const preview=field("detail-preview");
            tryVerify(()=>steps.visible && panel.questlineSteps().length>0 && steps.height>100);
            wait(150);
            snapshot("task-steps");
            const populatedHeight=steps.height;
            const previousPreviewHeight=preview.height;
            const original=panel.questline;
            try {
                panel.questline=Object.assign({},original,{steps:[]});
                tryVerify(()=>steps.height<populatedHeight-8);
                tryVerify(()=>preview.height>previousPreviewHeight);
            } finally {
                panel.questline=original;
            }
            tryVerify(()=>Math.abs(steps.height-populatedHeight)<2);
        }
        function test_shortcut_categories_filter_group_and_reset() {
            try {
            panel.open("shortcuts");
            const search = findChild(panel, "utility-search-input");
            const results = findChild(panel, "shortcut-results");
            const categoriesFlow = findChild(panel, "shortcut-categories");
            verify(categoriesFlow !== null);
            const capture = Array.from(categoriesFlow.children).find(item => item.objectName === "shortcut-category-capture");
            const all = Array.from(categoriesFlow.children).find(item => item.objectName === "shortcut-category-all");
            verify(capture !== undefined && all !== undefined);
            compare(panel.shortcutCategory, "all");
            compare(results.count, panel.shortcuts.length);
            const categories = panel.shortcutCategories.filter(item => item.id !== "all");
            let total = 0;
            for (const category of categories) {
                const members = panel.shortcuts.filter(item => item.category === category.id);
                verify(members.length > 0);
                total += members.length;
            }
            compare(total, panel.shortcuts.length);
            capture.clicked();
            compare(panel.shortcutCategory, "capture");
            verify(capture.selected && !all.selected);
            verify(Qt.colorEqual(capture.backgroundColor, panel.theme.colors.accent));
            verify(panel.filteredShortcuts.every(item => item.category === "capture"));
            search.text = "window";
            tryCompare(results, "count", 1);
            compare(panel.filteredShortcuts[0].action, "Window screenshot");
            search.text = "";
            all.clicked();
            const boundary = panel.filteredShortcuts.findIndex(item => item.category === "windows");
            verify(boundary > 0);
            results.currentIndex = boundary - 1;
            panel.moveShortcutSelection(1);
            compare(results.currentIndex, boundary);
            search.text = "workspaces";
            verify(panel.filteredShortcuts.length > 0);
            verify(panel.filteredShortcuts.every(item => item.category === "workspaces"));
            search.text = "";
            capture.clicked();
            panel.expanded = false;
            panel.open("shortcuts");
            compare(panel.shortcutCategory, "all");
            compare(results.count, panel.shortcuts.length);
            panel.expanded = false;
            } catch (error) { console.warn("shortcut_categories", error.message, String(error.stack)); throw error; }
        }
        function test_shortcuts_search_filters_keys_and_launches_filtered_result() {
            try {
            panel.open("shortcuts");
            const search = findChild(panel, "utility-search-input");
            const results = findChild(panel, "shortcut-results");
            verify(search !== null);
            tryCompare(search, "activeFocus", true);
            compare(results.count, panel.shortcuts.length);
            search.text = "GaMeMoDe";
            tryCompare(results, "count", 1);
            compare(panel.filteredShortcuts[0].action, "Toggle gamemode");
            search.text = "super+shift+z";
            tryCompare(results, "count", 1);
            compare(panel.filteredShortcuts[0].combo, "Super + Shift + Z");
            search.text = "no_such_shortcut";
            tryCompare(results, "count", 0);
            keyClick(Qt.Key_Escape);
            compare(search.text, "");
            verify(panel.expanded);
            search.text = "gamemode";
            tryCompare(results, "count", 1);
            keyClick(Qt.Key_Return);
            compare(panel.pendingShortcut[panel.pendingShortcut.length - 1], "gamemode");
            verify(!panel.expanded);
            wait(450);
            } catch (error) { console.warn("shortcut_search", error.message, String(error.stack)); throw error; }
        }
        function test_corner_and_full_height_tools_keep_their_sides() {
            const previous = panel.theme;
            try {
                companion.expanded = false;
                for (const page of ["spectrumdrop", "breaks", "night-color", "game-mode", "system-health", "shortcuts"])
                    for (const edge of ["top", "bottom", "left", "right"])
                        for (const style of ["full", "islands"])
                            for (const profile of ["standard", "detailed", "multimedia", "minimal", "gaming"]) {
                                panel.theme = Object.assign({}, previous, {barPosition:edge,barStyle:style,barProfile:profile,barProfiles:{}});
                                panel.page = page;
                                const rect = panel.panelGeometry;
                                const shown = !["minimal", "gaming"].includes(profile);
                                const top = shown && edge === "top" ? 34 : 8;
                                const bottom = panel.height - (shown && edge === "bottom" ? 34 : 8);
                                if (page === "shortcuts" || edge === "top")
                                    compare(rect.y, top);
                                if (page === "shortcuts" || edge !== "top")
                                    compare(rect.y + rect.height, bottom);
                                if (page === "shortcuts" || edge === "left")
                                    compare(rect.x, shown && edge === "left" ? 52 : 0);
                                else
                                    compare(rect.x + rect.width, panel.width - (shown && edge === "right" ? 52 : 0));
                                verify(rect.y >= top && rect.y + rect.height <= bottom);
                            }
                // Con un juego activo la barra desaparece y el widget sale pegado al borde.
                panel.page = "game-mode";
                for (const edge of ["top", "bottom", "left", "right"]) {
                    panel.theme = Object.assign({}, previous, {barPosition:edge,barStyle:"islands",barProfile:"standard",barProfiles:{},gamingActive:true});
                    const rect = panel.panelGeometry;
                    compare(edge === "top" ? rect.y : rect.y + rect.height, edge === "top" ? 0 : panel.height);
                    compare(edge === "left" ? rect.x : rect.x + rect.width, edge === "left" ? 0 : panel.width);
                }
            } finally { panel.theme = previous; panel.page = "questline"; }
        }
        function test_audio_open_tabs_and_successful_completion_only() {
            const sounds = findChild(panel, "test-questline-sounds");
            verify(sounds !== null);
            panel.expanded = false;
            sounds.events = [];
            panel.open("questline");
            compare(sounds.events.join(","), "open");
            panel.open("questline");
            compare(sounds.events.length, 1);
            panel.switchQuestlineTab("Tasks");
            panel.switchQuestlineTab("Scrolls");
            const count = sounds.events.length;
            panel.switchQuestlineTab("Scrolls");
            compare(sounds.events.length, count);
            verify(count > 1);
            tryCompare(workspace, "busy", false, 3000);
            panel.runQuestlineAction({action:"complete_task",id:"task-a",fixture_fail:true});
            tryCompare(workspace, "externalActions", 0, 3000);
            tryCompare(panel, "questlineError", "Fixture action failed", 3000);
            verify(!sounds.events.includes("complete"));
            panel.runQuestlineAction({action:"complete_task",id:"task-a"});
            tryCompare(workspace, "externalActions", 0, 3000);
            tryVerify(() => sounds.events.filter(event => event === "complete").length === 1, 3000);
        }
        function test_calculator_companion_preserves_questline_editor_data() {
            return ["top", "bottom", "left", "right"].map(edge => ({tag:edge, edge:edge}));
        }
        function test_calculator_companion_preserves_questline_editor(data) {
            const previousTheme = panel.theme;
            const previousTopInset = panel.topInset;
            panel.theme = Object.assign({}, panel.theme, {barPosition:data.edge, panelLeftInset:data.edge === "left" ? 52 : 0});
            panel.topInset = data.edge === "top" ? 34 : 8;
            try {
            panel.openQuestlineSearchResult({kind:"Scrolls", item:panel.questline.scrolls[0]});
            panel.questlineTab = "Scrolls";
            panel.beginQuestlineEdit(panel.questlineSelected);
            field("body").text = "Draft while calculating";
            const tab = panel.questlineTab;
            const selected = panel.questlineSelected;
            companion.open();
            wait(50);
            verify(panel.expanded);
            verify(companion.expanded);
            verify(companion.paired);
            compare(panel.questlineTab, tab);
            compare(panel.questlineSelected, selected);
            verify(panel.questlineEditing);
            compare(field("body").text, "Draft while calculating");
            const quest = panel.panelGeometry;
            const calc = companion.panelGeometry;
            verify(quest.width > 0 && quest.height > 0);
            verify(calc.width > 0 && calc.height > 0);
            verify(quest.x + quest.width + 7 <= calc.x || quest.y + quest.height + 7 <= calc.y);
            const input = findChild(companion.contentItem, "calculator-input");
            verify(input !== null);
            verify(companion.keyboardEnabled);
            verify(!panel.keyboardEnabled);
            const surface = findChild(panel.contentItem, "utility-surface");
            mouseClick(surface, surface.width / 2, 20);
            wait(30);
            verify(panel.keyboardEnabled);
            verify(!companion.keyboardEnabled);
            mouseClick(input, 10, 10);
            wait(30);
            verify(companion.keyboardEnabled);
            verify(!panel.keyboardEnabled);
            input.text = "123 + 45";
            companion.expanded = false;
            wait(20);
            verify(panel.expanded);
            companion.open();
            wait(20);
            compare(input.text, "123 + 45");
            compare(panel.questlineTab, tab);
            compare(field("body").text, "Draft while calculating");
            keyClick(Qt.Key_Escape);
            wait(30);
            verify(!companion.expanded);
            verify(panel.expanded);
            companion.open();
            wait(20);
            panel.expanded = false;
            wait(20);
            verify(companion.expanded);
            verify(!companion.paired);
            } catch (error) { console.warn("Calculator companion", error.message, String(error.stack)); throw error; }
            finally { panel.theme = previousTheme; panel.topInset = previousTopInset; }
        }
        function test_password_copy_confirmation_resets_and_repeated_copy_extends_it() {
            panel.open("password");
            wait(100);
            panel.password = "fixture-password";
            const copy = findChild(panel.contentItem, "password-copy");
            verify(copy !== null);
            mouseClick(copy);
            verify(panel.passwordCopied);
            verify(copy.label.indexOf("Password copied") >= 0);
            compare(copy.backgroundColor, panel.theme.colors.accent);
            wait(1400);
            mouseClick(copy);
            wait(1400);
            verify(panel.passwordCopied);
            tryCompare(panel, "passwordCopied", false, 1800);
            mouseClick(copy);
            panel.password = "another-fixture";
            verify(!panel.passwordCopied);
            mouseClick(copy);
            panel.expanded = false;
            verify(!panel.passwordCopied);
            panel.password = "";
            verify(!copy.enabled);
        }
        function test_global_search_and_navigation() {
            panel.questlineSearchQuery = "original scroll";
            compare(panel.questlineSearchResults.length, 1);
            compare(panel.questlineSearchResults[0].kind, "Scrolls");
            panel.openQuestlineSearchResult(panel.questlineSearchResults[0]);
            compare(panel.questlineTab, "Scrolls");
            compare(panel.questlineSelected.id, "scroll-a");
            assertCampaign("campaign-a");
            panel.questlineSearchQuery = "original step";
            compare(panel.questlineSearchResults.length, 1);
            panel.openQuestlineSearchResult(panel.questlineSearchResults[0]);
            compare(panel.questlineStepSelected.id, "step-a");
            verify(panel.questlineEditing);
            panel.questlineSearchQuery = "no-such-result";
            compare(panel.questlineSearchResults.length, 0);
            panel.questlineSearchQuery = "";
        }
        function test_discard_button_removes_only_chosen_draft_and_stale_view() {
            panel.switchQuestlineTab("Scrolls");
            const first = "Scrolls:discard-first";
            const second = "Scrolls:keep-second";
            workspace.drafts = ({
                [first]: {tab:"Scrolls",valid:false,payload:{action:"create_scroll"},view:{title:"Discard me",key:first,editing:true}},
                [second]: {tab:"Scrolls",valid:false,payload:{action:"create_scroll"},view:{title:"Keep me",key:second,editing:true}}
            });
            workspace.views = {Scrolls:{key:first,editing:true}};
            wait(40);
            const close = field("discard-draft-" + first);
            verify(close !== null); verify(close.visible);
            workspace.inFlight = {key:first,payload:{},revision:1};
            verify(!close.enabled);
            verify(!workspace.discard(first));
            workspace.inFlight = null;
            mouseClick(close);
            verify(!workspace.drafts[first]);
            verify(!!workspace.drafts[second]);
            verify(!workspace.views.Scrolls || workspace.views.Scrolls.key !== first);
            wait(200);
            const saved = JSON.parse(JSON.stringify(workspace.snapshot()));
            verify(!saved.drafts[first]);
            verify(!!saved.drafts[second]);
            panel.switchQuestlineTab("Tasks");
            panel.switchQuestlineTab("Scrolls");
            verify(!panel.questlineEditing);
            workspace.drafts = ({});
        }
        function assertCampaign(id) {
            compare(panel.questlineCampaignId,id);compare(panel.questlineScrollProjectId,id);compare(panel.questlineTreasuryCampaignId,id);
            compare(workspace.selectedProjectId,id);
        }
        function campaignButton(id) {
            const list=field("campaign-buttons");
            const index=list.model.findIndex(c=>c.id===id);
            list.positionViewAtIndex(index,ListView.Contain);wait(40);
            return list.itemAtIndex(index);
        }
        function test_lore_library_and_fellowship_use_the_widget_workspace() {
            panel.switchQuestlineTab("Lore Library");
            tryVerify(() => field("archive") && field("archive").visible);
            tryCompare(field("archive-title"), "text", "The First Chapter");
            compare(field("archive-description").text, "The complete story.");
            field("archive-section-class_quests").clicked();
            compare(field("archive-title").text, "First Trial");
            field("archive-section-achievements").clicked();
            compare(field("archive-title").text, "Explorer");

            panel.switchQuestlineTab("Fellowship");
            tryVerify(() => !!field("fellowship-member"));
            compare(field("fellowship-title").text, "Shared");
            compare(field("fellowship-member").text, "Ravi · editor");
            verify(field("fellowship-summary").text.includes("Your role: Companion"));
            compare(field("fellowship-invitations").count, 1);
            verify(!field("invitation-accept-letter").visible);
            field("fellowship-scrolls").clicked();
            compare(panel.questlineTab, "Scrolls");
            assertCampaign("shared");
            compare(panel.questlineSelected.id, "shared-scroll");
            verify(!field("edit-item").visible);
            panel.beginQuestlineEdit(panel.questlineSelected);
            verify(!panel.questlineEditing);
            panel.switchQuestlineTab("Fellowship");
            field("fellowship-tasks").clicked();
            compare(panel.questlineTab, "Tasks");
            assertCampaign("shared");
            compare(panel.questlineItems().length, 2);
            compare(field("fellowship-task-details").text, "In review · Assigned to Ravi · Assigned to you");
            field("fellowship-my-quests").clicked();
            compare(panel.questlineItems().map(item => item.id).join(","), "shared-task");
            panel.switchQuestlineTab("Fellowship");
            field("fellowship-sync").clicked();
            compare(panel.questlineTab, "Sync");
        }
        function team(role, mine) {
            const waiting = {name:"Sol",role:"Observer",identity:"key-sol",me:false,waiting:true};
            return Object.assign({}, panel.questline, {fellowship_management:true, widget_campaign_invite:true, profile_management:true,
                hero:{username:"Elena"},
                chronicles:[{id:"hers",project_id:"shared",title:"Mine",content:"Mine",author_username:"Elena",campaign:"Shared"},
                            {id:"his",project_id:"shared",title:"His",content:"His",author_username:"Ravi",campaign:"Shared"}],
                shared_task_details:{"shared-task":{assignees:["Ravi"],bearers:["key-ravi"],stance:"Review",assigned_to_me:!!mine}},
                shared_projects:[{id:"shared",title:"Shared",owner_username:"Elena",description:"An expedition together.",role:role,
                    open_tasks:1,completed_tasks:1,scroll_count:1,members:[{name:"Elena",role:role,identity:"key-elena",me:true,waiting:false},
                    {name:"Ravi",role:"Companion",identity:"key-ravi",me:false,waiting:false},waiting]}]});
        }
        function test_history_and_realm() {
            const staged = Object.assign({}, panel.questline, {week_xp:340,
                chapter:{id:"chapter_one",title:"Chapter One: The Notification Swarm",call_to_arms:"The Orders call upon all heroes across the Realm.",objectives:[{id:"tasks_completed",name:"Complete Quests",target:1000},{id:"focus_sessions",name:"Focus Sessions",target:500},{id:"tree_waterings",name:"Water The Evergrowth",target:2000}]},
                chapter_progress:{tasks_completed:132,focus_sessions:51,tree_waterings:293}, chapter_completed:false, chapter_history:[],
                history:[{id:"1",kind:"xp",type:"Complete Quest",text:"Publish the map",xp:50,day:"2026-12-31",time:"18:20"},{id:"2",kind:"story",type:"",text:"Acquired legendary relic: the Ancient Quill.",xp:0,day:"2026-12-31",time:"17:02"},{id:"3",kind:"xp",type:"Daily Quest",text:"Write 1 Scroll",xp:75,day:"2026-12-30",time:"09:15"}],
                realm:[{id:"r1",hero:"Ada",text:"completed 1 quest.",day:"2026-12-31",time:"18:00"},{id:"r2",hero:"",text:"A relic was found.",day:"2026-12-31",time:"17:40"}]});
            panel.questline = staged;
            panel.switchQuestlineTab("Lore Library");
            tryVerify(() => !!field("history-page")); wait(80);
            press("archive-section-history");
            compare(field("history").count, 3); compare(field("history-page").eventName("Complete Quest"), "Task finished"); compare(field("history-page").eventName("Unknown"), "Unknown");
            verify(field("history-day-0").visible && !field("history-day-1").visible && field("history-day-2").visible); verify(field("history-day-0").text.includes("2026"));
            compare(workspace.externalActions, 0); snapshot("history");
            press("archive-section-realm"); finishAction();
            panel.questline = staged; wait(50);
            compare(field("realm").count, 2); compare(field("history-page").chapterPercent, 13);
            snapshot("realm");
            press("archive-section-history"); press("archive-section-realm"); compare(workspace.externalActions, 0);
            press("realm-refresh"); finishAction();
            panel.questline = staged; wait(50);
            press("archive-section-lore"); verify(!field("history-page").visible);
        }
        function test_campaign_files_and_templates() {
            const staged = Object.assign({}, panel.questline, {campaign_files:true, profile_management:true,
                campaign_templates:[{id:"launch",name:"Event Launch",description:"Coordinate a workshop.",quests:["Define the audience","Book a place"]}]});
            panel.questline = staged;
            panel.switchQuestlineTab("Overview"); panel.selectQuestlineProject("campaign-a");
            const manager = findChild(panel, "questline-campaign-manager") || field("campaign-manager");
            manager.openForm(panel.questline.campaigns[0]); wait(50);
            verify(!field("template-launch") || !field("template-launch").visible);
            press("campaign-export"); finishAction(); panel.questline = staged;
            manager.openForm(null); wait(50);
            press("template-launch"); verify(field("campaign-preview").text.includes("Book a place")); verify(!field("campaign-name").visible);
            snapshot("templates");
            press("campaign-use"); finishAction(); compare(manager.mode, ""); panel.questline = staged;
            manager.openForm(null); wait(50);
            manager.importing = {path:"/tmp/trip.json",name:"Trip",description:"",tasks:4,steps:9}; wait(50);
            verify(field("campaign-preview").text.includes("4"));
            press("campaign-use"); finishAction(); panel.questline = staged;
            panel.switchQuestlineTab("Treasury"); panel.selectQuestlineProject("campaign-a"); wait(50);
            press("export-treasury"); finishAction();
        }
        function test_fellowship_chat_and_summary() {
            const staged = Object.assign({}, panel.questline, {fellowship_chat:true, fellowship_management:true, hero:{username:"Ravi",level:3,xp:0}, reactions:["👍","🔥"],
                messages:{shared:[{id:"m1",author:"Ravi",mine:true,text:"We leave at dawn.",day:"2026-12-31",time:"08:00",reactions:[]},
                    {id:"m2",author:"Elena",mine:false,text:"@Ravi the map is ready.",day:"2026-12-31",time:"08:10",reactions:["👍"]}]},
                shared_projects:[Object.assign({}, panel.questline.shared_projects[0], {role:"Owner",members:[{name:"Ravi",role:"Owner",identity:"key-ravi",me:true},{name:"Elena",role:"Companion",identity:"key-elena"}]})],
                chronicles:[{id:"log",project_id:"shared",title:"2026-12-31",description:"We camped.",author_username:"Ravi",visible:true,campaign:"Shared"}],
                scrolls:[{id:"shared-scroll",project_id:"shared",title:"Team notes",markdown_content:"Team decisions",campaign:"Shared",mine:true,only_mine:false,sealed:false}]});
            panel.questline = staged;
            panel.switchQuestlineTab("Fellowship"); tryVerify(() => !!field("fellowship-section-chat")); wait(80);
            press("fellowship-section-chat");
            compare(field("chat-messages").count, 2); verify(field("chat").mentionsMe(staged.messages.shared[1])); verify(!field("chat").mentionsMe(staged.messages.shared[0]));
            field("chat-input").text = "Hi @el"; wait(50);
            press("chat-mention-Elena"); compare(field("chat-input").text, "Hi @Elena ");
            press("chat-react-m2"); snapshot("chat");
            press("chat-send"); finishAction(); panel.questline = staged; wait(50);
            compare(field("chat-input").text, "");
            press("chat-reaction-1"); finishAction(); panel.questline = staged; wait(50);
            press("fellowship-section-summary"); wait(50);
            compare(field("briefing").groups[1].items.length, 1); compare(field("briefing").groups[0].items.length, 0);
            mouseClick(field("briefing-review")); wait(50); compare(field("briefing-tasks").count, 1);
            snapshot("summary");
            field("briefing").taskChosen(staged.search_tasks.find(item => item.id === "shared-task")); wait(50);
            compare(panel.questlineTab, "Tasks"); compare(panel.questlineSelected.id, "shared-task");
            panel.switchQuestlineTab("Scrolls"); panel.selectQuestlineProject("shared"); panel.questlineSelected = staged.scrolls[0]; wait(50);
            press("seal-scroll"); finishAction(); panel.questline = staged;
            panel.switchQuestlineTab("Chronicles"); panel.questlineCampaignId = "shared"; panel.questlineSelected = staged.chronicles[0]; wait(50);
            press("chronicle-visibility"); finishAction();
        }
        function test_hero_journey() {
            const adventure = (id, title, current, target) => ({id:id,title:title,quest_type:id,target_count:target,current_count:current,completed:current >= target ? 1 : 0});
            const staged = Object.assign({}, panel.questline, {hero_journey:true, today:"2027-01-01",
                hero:{username:"Tester",class:"Code Warlock",level:5,xp:10,xp_next_level:900,legend:"The Archivist",powers:[],specializations:[]},
                daily_adventures:[adventure("a","Complete 3 Tasks",1,3),adventure("b","Complete 2 Focus Sessions",0,2),adventure("c","Hydrate Fully",0,1),adventure("d","Write 1 Scroll",1,1),adventure("e","Water Your Tree",1,1)],
                reflections:[{id:"2026-12-30",title:"2026-12-30",what_went_well:"Finished the map.",what_can_improve:"Sleep earlier."},{id:"2026-12-28",title:"2026-12-28",what_went_well:"Rested.",what_can_improve:""}],
                titles:[{id:"archivist",name:"The Archivist",description:"Amass 50 journal entries or scrolls of thought.",unlocked:1,equipped:1},{id:"focused",name:"The Focused",description:"Complete 100 deep work focus sessions.",unlocked:1,equipped:0},{id:"relentless",name:"The Relentless",description:"Achieve a 30-day streak of questing.",unlocked:0,equipped:0}],
                relics:[{id:"ancient_quill",name:"Ancient Quill",description:"It writes with invisible ink.",unlocked:1,unlocked_at:""},{id:"rune_tablet",name:"Rune Tablet",description:"An ancient stone slab.",unlocked:0,unlocked_at:""}]});
            panel.questline = staged;
            panel.switchQuestlineTab("Hero");
            tryVerify(() => !!field("journey")); wait(80);
            compare(field("character-class").text, "Code Warlock · Level 5 · The Archivist");
            verify(!field("journey").visible);
            press("hero-today"); verify(field("journey").visible);
            compare(field("adventures").count, 5); compare(field("journey").adventuresDone, 2);
            verify(!field("reflection-save").enabled);
            field("reflection-well").text = " Good day ";
            wait(50); snapshot("today");
            press("reflection-save"); finishAction();
            compare(field("reflection-well").text, "");
            panel.questline = staged; wait(50);
            press("hero-honors"); snapshot("honors");
            verify(!field("wear-relentless").visible); verify(!field("wear-ancient_quill").visible);
            press("wear-focused"); finishAction();
            panel.questline = staged; wait(50);
            press("wear-archivist"); finishAction();
            panel.questline = staged; wait(50);
            press("hero-reflections"); press("reflection-2026-12-28");
            compare(field("journey").reflection.what_went_well, "Rested.");
            press("hero-class");
            for (const found of [["Sidequests",{id:"side",name:"Stretch"}],["Chronicles",{id:"log",title:"Log",project_id:"campaign-a"}]]) {
                panel.switchQuestlineTab("Tasks");
                panel.openQuestlineSearchResult({kind:found[0],item:found[1]}); wait(40);
                compare(panel.questlineTab, found[0]); compare(panel.questlineSelected.id, found[1].id);
            }
            panel.switchQuestlineTab("Tasks");
            panel.openQuestlineSearchResult({kind:"Reflections",item:staged.reflections[0]}); wait(80);
            compare(panel.questlineTab, "Hero"); compare(field("journey").reflection.id, "2026-12-30"); snapshot("reflections");
            panel.questline = Object.assign({}, staged, {today:"2026-12-30"}); press("hero-today");
            verify(!field("reflection-save").visible); verify(field("todays-reflection").visible);
            press("hero-class");
        }
        function test_campaign_milestones() {
            const tasks = count => ({kind:"tasks",target:count}), scrolls = count => ({kind:"scrolls",target:count}), age = count => ({kind:"age_days",target:count});
            const staged = Object.assign({}, panel.questline, {
                milestone_templates:[{id:"first_quest",name:"First Quest",description:"Start.",tier:1,xp_reward:150,requirements:[age(1),tasks(1),scrolls(1)]},
                    {id:"realm_builder",name:"Realm Builder",description:"Build.",tier:2,xp_reward:750,requirements:[age(7),tasks(10),scrolls(3),{kind:"active_days",target:5}]},
                    {id:"avatar_of_completion",name:"Avatar of Completion",description:"All.",tier:3,xp_reward:5000,requirements:[{kind:"total_tasks",target:100},{kind:"daily_adventures",target:25},{kind:"streak",target:30}]}],
                milestones:[{id:"m-first",project_id:"campaign-a",name:"First Quest",description:"",completed:0,xp_reward:150,tier:1,template_id:"first_quest",campaign:"Alpha"},
                    {id:"m-realm",project_id:"campaign-a",name:"Realm Builder",description:"",completed:0,xp_reward:750,tier:2,template_id:"realm_builder",campaign:"Alpha"},
                    {id:"m-old",project_id:"campaign-a",name:"Ship it",description:"",completed:1,xp_reward:100,tier:0,template_id:"",campaign:"Alpha"},
                    {id:"m-other",project_id:"campaign-b",name:"Elsewhere",description:"",completed:0,xp_reward:100,tier:0,template_id:"",campaign:"Beta"}],
                milestone_progress:{"campaign-a":{age_days:9,tasks:4,scrolls:1,active_days:3,total_tasks:40,streak:2}}});
            panel.questline = staged;
            panel.switchQuestlineTab("Overview"); panel.selectQuestlineProject("campaign-a"); wait(50);
            const view = field("milestones");
            verify(!view.visible);
            press("open-milestones"); verify(view.visible);
            compare(field("milestone-list").count, 3); compare(field("milestone-templates").count, 1);
            verify(field("milestone-claim-m-first").visible); verify(!field("milestone-claim-m-realm").visible);
            snapshot("milestones");
            press("milestone-claim-m-first"); finishAction();
            panel.questline = staged; wait(50);
            press("milestone-add-avatar_of_completion"); finishAction();
            panel.questline = staged; wait(50);
            press("milestone-delete-m-realm"); compare(workspace.externalActions, 0);
            press("milestone-confirm-m-realm"); finishAction();
            panel.questline = staged; wait(50);
            press("open-milestones"); verify(!view.visible);
            panel.openQuestlineSearchResult({kind:"Milestones",item:staged.milestones[3]}); wait(50);
            compare(panel.questlineCampaignId, "campaign-b"); verify(view.visible); compare(field("milestone-list").count, 1);
            panel.questlineMilestonesOpen = false;
        }
        function charted() {
            const branch = (id, parent, title, extra) => Object.assign({id:id,map_id:"plan",project_id:"campaign-a",parent_id:parent,title:title,collapsed:0,marked:0,hidden:0,color:-1,campaign:"Alpha"}, extra);
            return Object.assign({}, panel.questline, {campaign_atlas:true, maps:[{id:"plan",project_id:"campaign-a",name:"Launch plan"},{id:"other",project_id:"campaign-b",name:"Elsewhere"}],
                branches:[branch("root", "", "Launch plan"), branch("design", "root", "★ ✓ 1. Design", {color:5}), branch("logo", "design", "Logo", {color:5}), branch("site", "design", "Site", {color:5}),
                          branch("budget", "root", "2. Budget"), branch("team", "root", "3. Team", {collapsed:1}), branch("hire", "team", "Hire someone"), branch("secret", "root", "Surprise", {hidden:1})]});
        }
        function test_campaign_map() {
            panel.questline = charted();
            panel.switchQuestlineTab("Atlas"); panel.selectQuestlineProject("campaign-a");
            compare(panel.questlineTab, "Atlas");
            tryVerify(() => !!field("branch-root")); wait(80);
            const atlas = field("atlas"), ids = () => atlas.drawing.nodes.map(node => node.branch.id).sort().join(",");
            compare(ids(), "budget,design,logo,root,site,team");
            press("map-hidden"); compare(ids(), "budget,design,logo,root,secret,site,team"); press("map-hidden");
            const at = id => atlas.drawing.nodes.find(node => node.branch.id === id);
            compare(at("design").y, (at("logo").y + at("site").y) / 2);
            verify(at("logo").x > at("design").x + at("design").width);
            verify(!field("branch-new").visible);
            mouseClick(field("branch-design")); wait(50);
            compare(atlas.branchParts.text, "Design"); compare(atlas.branchParts.stars, 1); compare(atlas.branchParts.mark, "done");
            snapshot("atlas");
            press("branch-edit");
            compare(field("atlas-name").text, "Design");
            field("atlas-name").text = "Look"; press("atlas-save"); finishAction();
            compare(atlas.mode, "");
            panel.questline = charted(); atlas.branchId = "design"; wait(50);
            press("branch-mark"); finishAction();
            panel.questline = charted(); atlas.branchId = "design"; wait(50);
            press("branch-new"); field("atlas-name").text = "Poster"; press("atlas-save"); finishAction();
            panel.questline = charted(); atlas.branchId = "design"; wait(50);
            compare(new Set(atlas.tones.map(tone => tone.fill)).size, 16);
            press("branch-color"); snapshot("atlas-color"); field("color-8").activate(); finishAction();
            panel.questline = charted(); atlas.branchId = "design"; wait(50);
            press("branch-down"); finishAction();
            panel.questline = charted(); atlas.branchId = "root"; wait(50);
            verify(!field("branch-delete").visible && !field("branch-up").visible);
            atlas.branchId = "design"; press("branch-delete"); compare(workspace.externalActions, 0);
            press("atlas-confirm"); finishAction();
            panel.questline = charted(); wait(50);
            press("map-new"); field("atlas-name").text = "Second"; press("atlas-save"); finishAction();
            panel.questline = charted(); wait(50);
            panel.openQuestlineSearchResult({kind:"Atlas",item:panel.questline.branches[7]}); wait(80);
            compare(atlas.branchId, "secret"); verify(atlas.showHidden);
            atlas.showHidden = false;
            panel.questline = Object.assign(charted(), {campaign_atlas:false}); wait(50);
            verify(!field("map-new").visible && !field("branch-edit").visible);
        }
        function budgeted() {
            return Object.assign({}, panel.questline, {currencies:["USD","MXN","EUR"], budgets:{"campaign-a":{budget_minor:100000,currency_code:"USD"}},
                categories:[{id:"food",campaign_id:"campaign-a",name:"Food",entry_type:"Expense",budget_minor:20000,spent_minor:25000},
                            {id:"travel",campaign_id:"campaign-a",name:"Travel",entry_type:"Expense",budget_minor:0,spent_minor:0},
                            {id:"salary",campaign_id:"campaign-a",name:"Salary",entry_type:"Income",budget_minor:0,spent_minor:0}],
                entries:[{id:"lunch",title:"Lunch",campaign:"Alpha",campaign_id:"campaign-a",currency_code:"USD",entry_type:"Expense",status:"Paid",amount_minor:25000,category_id:"food"},
                         {id:"idea",title:"Idea",campaign:"Alpha",campaign_id:"campaign-a",currency_code:"USD",entry_type:"Expense",status:"Planned",amount_minor:9000,category_id:"food"}]});
        }
        function test_budget_categories_and_currency() {
            panel.questline = budgeted();
            panel.switchQuestlineTab("Treasury"); panel.selectQuestlineProject("campaign-a"); wait(80);
            verify(field("open-budget").label.endsWith("25%"));
            press("open-budget"); wait(80);
            verify(field("budget").visible && !field("edit-item").visible);
            verify(!field("budget-save").enabled);
            snapshot("budget");
            field("budget-amount").text = "12x";
            verify(!field("budget-save").enabled);
            field("budget-amount").text = "1250.50";
            press("budget-save"); finishAction();
            panel.questline = budgeted(); wait(80);
            compare(field("category-list").count, 2);
            press("category-edit-food");
            compare(field("category-amount-food").text, "200.00");
            field("category-amount-food").text = "";
            press("category-save-food"); finishAction();
            panel.questline = budgeted(); wait(80);
            field("category-type").activated(1); wait(50);
            compare(field("category-list").count, 1);
            verify(!field("category-edit-salary").visible);
            field("category-name").text = "Lottery";
            press("category-add"); finishAction();
            panel.questline = budgeted(); wait(80);
            field("currency").activated(1); wait(50);
            snapshot("currency");
            press("currency-save"); finishAction();
            panel.questline = budgeted(); wait(50);
            field("budget-amount").text = "77"; panel.selectQuestlineProject("campaign-b"); wait(50);
            compare(field("budget-amount").text, "");
            field("budget-amount").text = "50000000.10";
            verify(field("budget-save").enabled);
            compare(field("budget").amount("50000000.10"), 5000000010);
            panel.selectQuestlineProject("campaign-a"); wait(50);
            compare(field("budget-amount").text, "1000.00");
            press("open-budget");
            verify(!field("budget").visible);
            panel.questline = Object.assign(budgeted(), team("Companion"), {currencies:["USD"]});
            panel.questlineBudgetOpen = true; panel.selectQuestlineProject("shared"); wait(50);
            verify(!field("budget-save").visible && !field("category-add").visible && !field("currency").visible);
            panel.questlineBudgetOpen = false;
        }
        function foldered() {
            return Object.assign({}, panel.questline, {scroll_folders:true,
                folders:[{id:"outer",project_id:"campaign-a",name:"Ideas",parent_id:""},{id:"inner",project_id:"campaign-a",name:"Someday",parent_id:"outer"},
                         {id:"lost",project_id:"campaign-a",name:"Orphan",parent_id:"gone"},{id:"elsewhere",project_id:"campaign-b",name:"Work notes",parent_id:""}],
                scrolls:[{id:"scroll-a",project_id:"campaign-a",title:"Scroll",markdown_content:"original scroll",campaign:"Alpha",folder_id:""},
                         {id:"deep",project_id:"campaign-a",title:"Deep scroll",markdown_content:"deep",campaign:"Alpha",folder_id:"inner"}]});
        }
        function test_scrolls_are_organized_in_folders() {
            panel.questline = foldered();
            panel.switchQuestlineTab("Scrolls"); panel.selectQuestlineProject("campaign-a"); wait(80);
            const rows = () => panel.questlineRows().map(row => (row.back ? "<" : row.folder ? "/" : "") + row.title + (row.folder && !row.back ? row.count : "")).join(",");
            compare(rows(), "/Ideas1,/Orphan0,Scroll");
            snapshot("folders");
            panel.openQuestlineFolder("outer"); wait(50);
            compare(rows(), "<Ideas,/Someday1");
            compare(panel.questlineSelected, null);
            press("new-folder");
            verify(!field("folder-save").enabled);
            field("folder-name").text = "Maps";
            press("folder-save"); finishAction();
            panel.questline = foldered(); wait(50);
            panel.openQuestlineFolder("inner"); wait(50);
            compare(rows(), "<Ideas / Someday,Deep scroll");
            press("edit-folder");
            compare(field("folder-parent").model.join(","), "Top of the campaign,Ideas,Orphan");
            field("folder-name").text = "Later";
            field("folder-parent").activated(0);
            snapshot("folder-editor");
            press("folder-save"); finishAction();
            panel.questline = foldered(); panel.openQuestlineFolder("inner"); wait(50);
            press("edit-folder"); press("folder-delete");
            compare(workspace.externalActions, 0);
            press("folder-delete"); finishAction();

            panel.questline = foldered(); panel.openQuestlineFolder(""); wait(50);
            compare(panel.questlineSelected.id, "scroll-a");
            compare(field("move-scroll").model.join(","), "Alpha / Ideas,Alpha / Ideas / Someday,Alpha / Orphan,Beta,Beta / Work notes");
            field("move-scroll").activated(1); finishAction();

            panel.questline = foldered();
            panel.openQuestlineSearchResult({kind:"Scrolls",item:panel.questline.scrolls[1]}); wait(50);
            compare(panel.questlineFolderId, "inner");
            compare(panel.questlineSelected.id, "deep");
            panel.beginQuestlineEdit(null);
            field("title").text = "Inside"; field("body").text = "";
            compare(panel.questlineDraftPayload().payload.folder_id, "inner");
            panel.leaveQuestlineEditor();
            panel.selectQuestlineProject("campaign-b");
            compare(panel.questlineFolderId, "");
        }
        function test_fellowship_answers_invitations_and_manages_members() {
            panel.questline = team("Owner");
            panel.switchQuestlineTab("Fellowship");
            tryVerify(() => !!field("invitation-accept-letter"));
            wait(100);
            snapshot("fellowship");
            press("fellowship-refresh"); finishAction();
            panel.questline = team("Owner"); wait(50);
            press("invitation-decline-letter"); finishAction();
            panel.questline = team("Owner"); wait(50);
            press("invitation-accept-letter"); finishAction();
            panel.questline = team("Owner"); wait(50);
            verify(!field("member-remove-key-elena").visible);
            verify(!field("member-remove-key-sol").visible);
            press("member-remove-key-ravi");
            compare(workspace.externalActions, 0);
            snapshot("fellowship-remove");
            press("member-confirm-key-ravi"); finishAction();
            panel.questline = team("Owner"); wait(50);
            press("fellowship-invite");
            compare(panel.questlineTab, "Overview");
            compare(panel.questlineInviteCampaignId, "shared");
            panel.questlineInviteCampaignId = "";
        }
        function test_shared_campaigns_follow_the_role() {
            panel.questline = team("Owner");
            panel.switchQuestlineTab("Tasks"); panel.selectQuestlineProject("shared");
            panel.selectQuestlineItem(panel.questlineItems().find(item => item.id === "shared-task")); wait(100);
            verify(field("edit-item").visible);
            snapshot("shared-task");
            const stance = field("stance"), assign = field("assign");
            verify(stance.visible && assign.visible);
            stance.activated(3); finishAction();
            panel.questline = team("Owner");
            panel.switchQuestlineTab("Tasks"); panel.selectQuestlineProject("shared");
            panel.selectQuestlineItem(panel.questlineItems().find(item => item.id === "shared-task")); wait(100);
            field("assign").activated(0); finishAction();

            panel.questline = team("Companion");
            panel.switchQuestlineTab("Tasks"); panel.selectQuestlineProject("shared");
            panel.selectQuestlineItem(panel.questlineItems().find(item => item.id === "shared-task")); wait(100);
            verify(field("edit-item").visible);
            verify(!field("stance").visible && !field("assign").visible);
            panel.questline = team("Companion", true); wait(50);
            verify(field("stance").visible && !field("assign").visible);
            panel.switchQuestlineTab("Chronicles");
            verify(panel.questlineCanChange("Chronicles", panel.questline.chronicles[0]));
            verify(!panel.questlineCanChange("Chronicles", panel.questline.chronicles[1]));
            verify(panel.questlineCanChange("Treasury", {campaign_id:"shared",mine:true,status:"Planned"}));
            verify(!panel.questlineCanChange("Treasury", {campaign_id:"shared",mine:true,status:"Paid"}));
            verify(!panel.questlineCanChange("Scrolls", {project_id:"shared",sealed:true}));
            panel.switchQuestlineTab("Overview"); panel.selectQuestlineProject("shared");
            verify(!field("edit-campaign").visible);

            panel.questline = team("Observer");
            panel.switchQuestlineTab("Tasks"); panel.selectQuestlineProject("shared");
            verify(panel.questlineReadOnly);
            verify(!panel.questlineEditableCampaigns().some(campaign => campaign.id === "shared"));
            panel.beginQuestlineEdit(null);
            verify(!panel.questlineEditing);
        }
        function test_shared_scroll_saves_with_the_version_it_started_from() {
            panel.questline = team("Companion");
            panel.switchQuestlineTab("Scrolls"); panel.selectQuestlineProject("shared"); wait(50);
            panel.beginQuestlineEdit(panel.questlineItems().find(item => item.id === "shared-scroll"));
            verify(panel.questlineEditing);
            field("body").text = "Team decisions, revised";
            panel.rememberQuestline(); workspace.flush();
            tryVerify(() => workspace.status(panel.questlineDraftKey) === "Autosaved", 4000);
        }
        function test_native_campaign_invite_uses_selected_campaign() {
            panel.questline = Object.assign({}, panel.questline, {
                widget_campaign_invite: true, profile_key: "invite-fixture:"
            });
            panel.switchQuestlineTab("Overview");
            panel.selectQuestlineProject("campaign-b");
            field("share-campaign").clicked();
            verify(field("invite-key").visible);
            compare(field("invite-key").background.color, panel.theme.colors.surface_alt);
            compare(field("invite-key").color, panel.theme.colors.foreground);
            compare(field("invite-role").background.color, panel.theme.colors.surface_alt);
            compare(field("invite-role").popup.background.color, panel.theme.colors.surface_alt);
            field("invite-key").text = "a".repeat(64);
            verify(field("send-invitation").enabled);
            field("send-invitation").clicked();
            tryCompare(panel, "questlineInviteCampaignId", "");
            verify(!panel.questlineInvitePending);
        }
        function test_overview_scopes_records_and_sharing_to_selected_campaign() {
            panel.questline = Object.assign({}, panel.questline, {widget_campaign_invite: true});
            panel.switchQuestlineTab("Overview");
            panel.selectQuestlineProject("campaign-a");
            compare(panel.questlineTab, "Overview");
            compare(field("overview-campaign").text, "Alpha");
            compare(panel.questlineOverviewTasks.map(item => item.id).join(","), "task-a");
            compare(panel.questlineOverviewScrolls.map(item => item.id).join(","), "scroll-a");
            verify(field("share-campaign").visible);
            panel.selectQuestlineProject("shared");
            compare(field("overview-campaign").text, "Shared");
            compare(panel.questlineOverviewTasks.length, 0);
            compare(panel.questlineOverviewScrolls.map(item => item.id).join(","), "shared-scroll");
            verify(!field("share-campaign").visible);
        }
        function test_campaign_selector_stays_visible_on_every_tab() {
            try {
            for (const tab of field("tabs").model) {
                panel.switchQuestlineTab(tab);wait(30);
                verify(field("campaign-bar").visible,tab);
                mouseClick(campaignButton("campaign-b"));wait(30);assertCampaign("campaign-b");
                const expectedTab = ["Overview", "Tasks", "Scrolls", "Atlas", "Treasury"].includes(tab) ? tab : "Tasks";
                compare(panel.questlineTab, expectedTab, tab + " campaign switch destination");
                verify(!panel.questlineEditing);
                mouseClick(campaignButton("campaign-a"));wait(30);assertCampaign("campaign-a");
            }
            panel.switchQuestlineTab("Overview");
            mouseClick(campaignButton("campaign-b"));wait(30);
            panel.expanded=false;panel.open("questline");wait(100);
            assertCampaign("campaign-b");verify(field("campaign-bar").visible);
            } catch(error) {console.warn("test_campaign_selector_stays_visible_on_every_tab",error.message,String(error.stack));throw error;}
        }
        function test_campaign_switch_from_scroll_editor_keeps_draft() {
            try {
            panel.switchQuestlineTab("Scrolls");panel.selectQuestlineProject("campaign-a");
            panel.beginQuestlineEdit(panel.questlineSelected);
            field("body").text="# Preserved draft\n\n[Example](https://example.com)";
            panel.rememberQuestline();
            const key=panel.questlineDraftKey;
            const body=field("body").text;
            verify(field("campaign-bar").visible);
            mouseClick(campaignButton("campaign-b"));wait(50);
            assertCampaign("campaign-b");verify(!panel.questlineEditing);
            compare(workspace.drafts[key].view.body,body);
            compare(workspace.drafts[key].view.campaignId,"campaign-a");
            panel.restoreQuestline("Scrolls",workspace.drafts[key].view);wait(50);
            assertCampaign("campaign-a");compare(field("body").text,body);
            } catch(error) {console.warn("test_campaign_switch_from_scroll_editor_keeps_draft",error.message,String(error.stack));throw error;}
        }
        function test_scroll_editor_follows_keyboard_cursor() {
            try {
            panel.switchQuestlineTab("Scrolls");
            panel.beginQuestlineEdit(panel.questline.scrolls[0]);
            wait(50);
            const body = field("body");
            const viewport = field("editor-scroll");
            body.text = Array.from({length:150}, (_, i) => "Line " + i).join("\n");
            body.cursorPosition = 0;
            body.forceActiveFocus();
            wait(50);
            function cursorVisible() {
                return body.cursorRectangle.y >= viewport.contentY - 1
                    && body.cursorRectangle.y + body.cursorRectangle.height <= viewport.contentY + viewport.height + 1;
            }
            verify(viewport.contentHeight > viewport.height);
            keyClick(Qt.Key_End, Qt.ControlModifier);
            tryVerify(cursorVisible);
            verify(viewport.contentY > 0);
            keyClick(Qt.Key_Home, Qt.ControlModifier);
            tryVerify(cursorVisible);
            compare(viewport.contentY, 0);
            for (let i = 0; i < 100; i++) keyClick(Qt.Key_Down, Qt.ShiftModifier);
            tryVerify(cursorVisible);
            verify(body.selectedText.length > 0);
            keyClick(Qt.Key_End, Qt.ControlModifier);
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_N);
            tryVerify(cursorVisible);
            } catch(error) { console.warn("cursor regression", error.message, String(error.stack)); throw error; }
        }
        function test_scroll_markdown_renders_and_edit_preserves_source() {
            const markdown = "# Heading\n\n**Bold** and *italic* with [Example](https://example.com).\nNext line stays separate.\n\n- First\n- Second\n\n> Quote\n\n```text\ncode <literal>\n```\n\n| Name | Value |\n| --- | --- |\n| Item | 42 |\n";
            panel.questline=Object.assign({},panel.questline,{
                scrolls:panel.questline.scrolls.map(item=>item.id==="scroll-a" ? Object.assign({},item,{markdown_content:markdown}) : item)
            });
            panel.switchQuestlineTab("Scrolls");
            panel.selectQuestlineScrollProject("campaign-a");
            wait(50);
            const detail=field("detail-text");
            compare(detail.textFormat,TextEdit.MarkdownText);
            verify(detail.readOnly);
            const rendered=detail.getText(0,detail.length);
            verify(rendered.includes("Heading"));
            verify(rendered.includes("Bold and italic"));
            verify(/Example\.[\n\u2028\u2029]Next line stays separate\./.test(rendered), rendered);
            verify(rendered.includes("code <literal>"));
            verify(rendered.includes("Item"));verify(rendered.includes("42"));
            verify(!rendered.includes("# Heading"));
            verify(!rendered.includes("**Bold**"));
            verify(!rendered.includes("[Example]"));
            let linkFound=false;
            for(let i=0;i<detail.length;i++) {
                const rect=detail.positionToRectangle(i);
                if(detail.linkAt(rect.x+1,rect.y+rect.height/2)==="https://example.com") {linkFound=true;break;}
            }
            verify(linkFound);
            panel.beginQuestlineEdit(panel.questlineSelected);wait(30);
            compare(field("body").textFormat,TextEdit.PlainText);
            compare(field("body").text,markdown);
            compare(panel.questlineDraftPayload().payload.content,markdown);
            panel.leaveQuestlineEditor();wait(30);
            compare(field("detail-text").textFormat,TextEdit.MarkdownText);
            panel.switchQuestlineTab("Tasks");wait(30);
            compare(field("detail-text").textFormat,TextEdit.PlainText);
        }
        function linkColors(detail) {
            const colors={};
            for(let i=0;i<detail.length;i++) {
                const rect=detail.positionToRectangle(i);
                const link=detail.linkAt(rect.x+2,rect.y+rect.height/2);
                if(!link) continue;
                detail.select(i,i+1);
                colors[link]=String(detail.cursorSelection.color);
            }
            detail.deselect();
            return colors;
        }
        function showLinks(kind,id,field_,value) {
            panel.questline=Object.assign({},panel.questline,{[kind]:panel.questline[kind].map(item=>item.id===id ? Object.assign({},item,{[field_]:value}) : item)});
        }
        function test_preview_links_use_the_theme_accent() {
            const url="https://euroysx.github.io/asciiwm/";
            const accent=String(panel.featureAccent);
            showLinks("scrolls","scroll-a","markdown_content","See "+url+" and [named](https://example.com/a).\n\nPlain text");
            panel.switchQuestlineTab("Scrolls");panel.selectQuestlineScrollProject("campaign-a");wait(80);
            const detail=field("detail-text");
            compare(linkColors(detail),{[url]:accent,"https://example.com/a":accent});
            detail.select(0,1);verify(String(detail.cursorSelection.color)!==accent);detail.deselect();

            const long=("Words with "+url+" inside a long scroll.\n\n").repeat(400);
            showLinks("scrolls","scroll-a","markdown_content",long);panel.questlineSelected=panel.questline.scrolls.find(item=>item.id==="scroll-a");wait(80);
            verify(detail.length>10000);const began=Date.now();detail.paintLinks();
            const spent=Date.now()-began;console.log("paintLinks",detail.length,"characters",spent,"ms");
            compare(linkColors(detail),{[url]:accent});
            verify(spent<400,"painting took "+spent+" ms");

            const description="First <b>line</b>  (see "+url+").\nSecond & last";
            showLinks("tasks","task-a","description",description);
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineProject("campaign-a");wait(80);
            compare(detail.getText(0,detail.length).replace(/[\u2028\u2029]/g,"\n"),description);
            compare(linkColors(detail),{[url]:accent});
            showLinks("tasks","task-a","description","No links\nhere <i>either</i>");panel.questlineSelected=panel.questline.tasks.find(item=>item.id==="task-a");wait(80);
            compare(detail.textFormat,TextEdit.PlainText);
            compare(detail.getText(0,detail.length).replace(/[\u2028\u2029]/g,"\n"),"No links\nhere <i>either</i>");
        }
        function test_dashboard_calendar_click_opens_the_exact_step() {
            dashboard.expanded=true;
            wait(150);
            const calendar=findChild(dashboard.contentItem,"dashboard-calendar");
            verify(calendar!==null);
            calendar.today=new Date(2026,9,18,12);calendar.month=new Date(2026,9,1);
            calendar.selectedDate="2026-10-18";
            panel.questline=Object.assign({},panel.questline,{
                tasks:panel.questline.tasks.map(item=>Object.assign({},item,{due_date:"2026-10-18"})),
                steps:panel.questline.steps.map(item=>Object.assign({},item,{due_date:"2026-10-18"}))
            });
            wait(80);
            compare(calendar.selectedEntries.length,2);
            const agenda=findChild(calendar,"calendar-agenda");
            const index=calendar.selectedEntries.findIndex(item=>item.stepId==="step-a");
            verify(index>=0);verify(agenda.itemAtIndex(index)!==null);
            mouseClick(agenda.itemAtIndex(index));
            tryCompare(panel,"questlineDueTarget",null,3000);
            compare(dashboard.expanded,false);
            compare(panel.questlineStepSelected.id,"step-a");
            compare(panel.questlineStepParent.id,"task-a");
        }
        function test_calendar_task_opens_its_campaign_and_detail() {
            panel.switchQuestlineTab("Scrolls");
            panel.selectQuestlineScrollProject("campaign-b");
            panel.openQuestlineDueItem("task-a", "");
            tryCompare(panel,"questlineDueTarget",null,3000);
            compare(panel.questlineTab,"Tasks");
            assertCampaign("campaign-a");
            compare(panel.questlineSelected.id,"task-a");
            verify(!panel.questlineEditing);
        }
        function test_calendar_step_waits_for_workspace_and_opens_exact_step() {
            workspace.ready=false;
            panel.openQuestlineDueItem("task-a","step-a");
            tryCompare(panel,"questlineDueReady",true,3000);
            verify(panel.questlineDueTarget!==null);
            workspace.ready=true;
            tryCompare(panel,"questlineDueTarget",null,3000);
            compare(panel.questlineTab,"Tasks");assertCampaign("campaign-a");
            compare(panel.questlineSelected.id,"task-a");
            compare(panel.questlineStepParent.id,"task-a");
            compare(panel.questlineStepSelected.id,"step-a");
            compare(field("title").text,"Step");verify(panel.questlineEditing);
        }
        function test_calendar_step_restores_unfinished_draft() {
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineTaskProject("campaign-a");
            panel.beginQuestlineStepEdit(panel.questline.steps[0]);
            field("title").text="";field("body").text="Unfinished step from the calendar";
            panel.rememberQuestline();
            panel.openQuestlineDueItem("task-a","step-a");
            tryCompare(panel,"questlineDueTarget",null,3000);
            compare(field("title").text,"");
            compare(field("body").text,"Unfinished step from the calendar");
            compare(panel.questlineStepSelected.id,"step-a");
            verify(panel.questlineEditing);
        }
        function test_search_unified_opens_exact_item_and_rejects_another_profile() {
            const previous = panel.questline;
            try {
                panel.questline = Object.assign({},previous,{profile_key:"unified-search-fixture:"});
                panel.unifiedQuestlineTarget = {id:"scroll-a",section:"Scrolls",profile:"unified-search-fixture:"};
                panel.continueUnifiedQuestlineResult();
                compare(panel.questlineTab,"Scrolls");
                compare(panel.questlineSelected.id,"scroll-a");
                panel.unifiedQuestlineTarget = {id:"task-a",section:"Tasks",profile:"unified-search-fixture:",action:"edit"};
                panel.continueUnifiedQuestlineResult();
                compare(panel.questlineSelected.id,"task-a");verify(panel.questlineEditing);
                panel.unifiedQuestlineTarget = {id:"task-a",section:"Tasks",profile:"another-profile:"};
                panel.continueUnifiedQuestlineResult();
                verify(panel.questlineError.length>0);
                compare(panel.questlineSelected.id,"task-a");
            } finally { panel.questline=previous; panel.unifiedQuestlineTarget=null; }
        }
        function test_calendar_missing_item_reports_error_without_opening_another_task() {
            panel.openQuestlineDueItem("missing-task","step-a");
            tryCompare(panel,"questlineDueTarget",null,3000);
            verify(panel.questlineError.indexOf("no longer available")>=0);
            verify(!panel.questlineStepSelected || panel.questlineStepSelected.id!=="missing-task");
        }
        function test_campaign_buttons_share_selection_and_filter_all_three_tabs() {
            try {
            panel.questline=Object.assign({},panel.questline,{
                tasks:panel.questline.tasks.concat([{id:"task-b",project_id:"campaign-b",title:"Beta task",campaign:"Beta"}]),
                scrolls:panel.questline.scrolls.concat([{id:"scroll-b",project_id:"campaign-b",title:"Beta scroll",campaign:"Beta",markdown_content:"Beta notes"}]),
                entries:[{id:"entry-b",campaign_id:"campaign-b",title:"Beta entry",campaign:"Beta",amount_minor:100,currency_code:"USD",entry_type:"Expense",status:"Planned"}]
            });
            panel.switchQuestlineTab("Tasks");wait(50);
            const beta=campaignButton("campaign-b");verify(beta!==null);mouseClick(beta);wait(50);
            assertCampaign("campaign-b");compare(beta.backgroundColor,panel.theme.colors.accent);
            compare(campaignButton("campaign-a").backgroundColor,panel.theme.colors.surface_alt);
            compare(panel.questlineItems()[0].id,"task-b");
            mouseClick(field("tabs").itemAt(field("tabs").model.indexOf("Treasury")));wait(50);assertCampaign("campaign-b");compare(panel.questlineItems()[0].id,"entry-b");
            mouseClick(field("tabs").itemAt(field("tabs").model.indexOf("Scrolls")));wait(50);assertCampaign("campaign-b");compare(panel.questlineItems()[0].id,"scroll-b");
            mouseClick(campaignButton("campaign-a"));wait(50);assertCampaign("campaign-a");compare(panel.questlineItems()[0].id,"scroll-a");
            mouseClick(field("tabs").itemAt(field("tabs").model.indexOf("Tasks")));wait(50);assertCampaign("campaign-a");compare(panel.questlineItems()[0].id,"task-a");
            panel.switchQuestlineTab("Treasury");wait(30);mouseClick(campaignButton("campaign-b"));wait(30);assertCampaign("campaign-b");
            panel.switchQuestlineTab("Scrolls");wait(30);assertCampaign("campaign-b");compare(panel.questlineItems()[0].id,"scroll-b");
            panel.switchQuestlineTab("Tasks");wait(30);assertCampaign("campaign-b");compare(panel.questlineItems()[0].id,"task-b");
            } catch(e) {console.warn("campaign_buttons",e.message,String(e.stack));throw e;}
        }
        function test_campaign_empty_projects_remain_selected_and_reopen() {
            try {
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineTaskProject("campaign-b");
            for(const tab of ["Scrolls","Treasury","Chronicles","Tasks"]) {
                panel.switchQuestlineTab(tab);wait(30);assertCampaign("campaign-b");compare(panel.questlineItems().length,0);
                verify(panel.questlineProjects().some(c=>c.id==="campaign-b"));
            }
            panel.expanded=false;panel.open("questline");wait(100);assertCampaign("campaign-b");
            } catch(e) {console.warn("campaign_empty",e.message,String(e.stack));throw e;}
        }
        function test_campaign_switch_preserves_other_campaign_draft() {
            try {
            panel.switchQuestlineTab("Scrolls");panel.selectQuestlineScrollProject("campaign-a");panel.beginQuestlineEdit(null);
            field("body").text="A private unfinished Alpha draft";panel.rememberQuestline();const key=panel.questlineDraftKey;
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineTaskProject("campaign-b");
            panel.switchQuestlineTab("Scrolls");wait(50);assertCampaign("campaign-b");verify(!panel.questlineEditing);
            compare(workspace.drafts[key].view.body,"A private unfinished Alpha draft");verify(!workspace.drafts[key].valid);
            panel.restoreQuestline("Scrolls",workspace.drafts[key].view);wait(50);assertCampaign("campaign-a");verify(panel.questlineEditing);
            compare(field("body").text,"A private unfinished Alpha draft");
            } catch(e) {console.warn("campaign_draft",e.message,String(e.stack));throw e;}
        }
        function test_campaign_overflow_scrolls_and_reveals_selection() {
            try {
            panel.questline=Object.assign({},panel.questline,{campaigns:panel.questline.campaigns.concat(Array.from({length:35},(_,i)=>({id:"extra-"+i,name:"Project "+String(i).padStart(2,"0"),is_shared:false})))});
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineTaskProject("extra-34");wait(100);
            const list=field("campaign-buttons");verify(list.contentWidth>list.width);verify(list.contentX>0);verify(!field("campaign-scroll").visible);
            const button=campaignButton("extra-34");verify(button!==null);compare(button.backgroundColor,panel.theme.colors.accent);
            const previous=list.contentX;mouseWheel(list,list.width/2,list.height/2,0,120);wait(100);verify(list.contentX<previous);
            } catch(e) {console.warn("campaign_overflow",e.message,String(e.stack));throw e;}
        }
        function test_settings_preserves_draft_and_resets_on_profile_change() {
            panel.questline = Object.assign({}, panel.questline, {profile_key:"settings-test:", settings:{streak_workday_mask:127,streak_active_from:0,streak_active_to:24,quest_visibility_horizon_days:15,hydration_enabled:false,hydration_target:8,hydration_interval_mins:60,hydration_active_from:9,hydration_active_to:18,hydration_pause_focus:false}});
            panel.switchQuestlineTab("Settings");
            const editor = findChild(panel, "questline-settings");
            verify(editor !== null);
            verify(editor.visible);
            compare(editor.values.hydration_target, 8);
            editor.setValue("hydration_target", 12);
            panel.switchQuestlineTab("Tasks");
            panel.switchQuestlineTab("Settings");
            compare(editor.values.hydration_target, 12);
            verify(editor.dirty);
            editor.reset();
            compare(editor.values.hydration_target, 8);
            editor.setValue("hydration_target", 10);
            panel.questline = Object.assign({}, panel.questline, {profile_key:"changed-profile:"});
            compare(editor.dirty, false);
            compare(editor.values.hydration_target, 8);
            editor.setValue("hydration_target", 10);
            const save = findChild(panel, "questline-settings-save");
            verify(save.enabled);
            save.clicked();
            tryCompare(editor, "dirty", false, 3000);
            tryCompare(workspace, "externalActions", 0, 3000);
            compare(panel.questlineError, "");
        }
        function test_campaign_tab_order_places_sidequests_after_hero() {
            compare(field("tabs").model,["Overview","Tasks","Scrolls","Atlas","Treasury","Chronicles","Tree","Focus","Hero","Sidequests","Lore Library","Fellowship","Settings","Sync"]);
        }
        function test_campaign_scrolls_without_visible_scrollbar_across_tabs() {
            panel.questline=Object.assign({},panel.questline,{campaigns:panel.questline.campaigns.concat(Array.from({length:35},(_,i)=>({id:"extra-"+i,name:"Project "+String(i).padStart(2,"0"),is_shared:false})))});
            for (const tab of ["Tasks","Treasury","Scrolls","Chronicles"]) {
                panel.switchQuestlineTab(tab);wait(30);
                const scroll=field("campaign-scroll");verify(!scroll.visible);
                const campaigns=field("campaign-bar");
                const tabs=field("tabs").itemAt(0).parent;
                verify(campaigns.y+campaigns.height<=tabs.y);
                const list=field("campaign-buttons");
                list.contentX=0;mouseWheel(list,list.width/2,list.height/2,0,-120);wait(30);
                verify(list.contentX>0);
            }
        }
        function test_character_header_shows_live_profile_and_xp_across_tabs() {
            try {
            const hero={username:"Igor",class:"Task Paladin",level:5,xp:125,xp_next_level:500};
            panel.questline=Object.assign({},panel.questline,{hero:hero});
            for (const tab of ["Tasks","Treasury","Scrolls","Chronicles"]) {
                panel.switchQuestlineTab(tab);wait(30);
                verify(field("character-header").visible);
                compare(field("character-name").text,"Igor");
                compare(field("character-class").text,"Task Paladin · Level 5");
                compare(field("character-xp-label").text,"125 / 500 XP");
                compare(field("character-header").progress,0.25);
                compare(field("character-xp-fill").width,field("character-xp-track").width*0.25);
            }
            const preview=Quickshell.env("SPECTRUM_QUESTLINE_PREVIEW");
            if (preview) grabImage(panel.contentItem).save(preview);
            panel.questline=Object.assign({},panel.questline,{hero:Object.assign({},hero,{xp:250})});wait(30);
            compare(field("character-header").progress,0.5);
            panel.questline=Object.assign({},panel.questline,{hero:{username:"Igor",class:"Task Paladin",level:100,xp:0,xp_next_level:0}});wait(30);
            compare(field("character-header").progress,1);
            panel.questline=Object.assign({},panel.questline,{hero:Object.assign({},hero,{xp_next_level:undefined})});wait(30);
            compare(field("character-header").progress,0);compare(field("character-xp-label").text,"125 XP");
            panel.questline=Object.assign({},panel.questline,{hero:null});wait(30);
            verify(!field("character-header").visible);
            } catch(error) {console.warn("character_header",error.message,String(error.stack));throw error;}
        }
        function test_plan_order_cost_and_comments() {
            const task = id => ({id:id,project_id:"campaign-a",title:"Task " + id.slice(-1).toUpperCase(),description:"",priority:"Medium",campaign:"Alpha",completed:false});
            const staged = Object.assign({}, panel.questline, {task_planning:true, fellowship_management:true, tasks:[task("task-a"),task("task-b"),task("task-c")],
                search_tasks:[task("task-a"),task("task-b"),task("task-c")].concat(panel.questline.search_tasks.filter(item => item.project_id === "shared")),
                task_blockers:{"task-a":[{id:"task-b",title:"Task B",completed:false}]},
                task_costs:{"task-a":{estimated_minor:1500,actual_minor:null,billable_minor:null,payment_status:"NotBillable",currency_code:"MXN",recorded:false}},
                task_comments:{"shared-task":[{id:"c1",author:"Ravi",mine:true,text:"Almost there",edited:false,day:"2026-12-31",time:"08:00"},{id:"c2",author:"Elena",mine:false,text:"Great",edited:true,day:"2026-12-31",time:"08:05"}]}});
            const pick = (campaign, id) => { panel.questline = staged; panel.switchQuestlineTab("Tasks"); panel.selectQuestlineProject(campaign); panel.questlineSelected = staged.search_tasks.find(item => item.id === id); wait(60); };
            pick("campaign-a", "task-a");
            press("task-section-order"); verify(!field("become-step").visible); snapshot("order");
            field("blocker-add").activated(0); finishAction(); pick("campaign-a", "task-a");
            press("blocker-remove-task-b"); finishAction(); pick("campaign-a", "task-a");
            press("task-section-steps"); press("step-promote-step-a"); finishAction(); pick("campaign-a", "task-a");
            press("task-section-cost"); compare(field("cost-estimated").text, "15.00");
            field("cost-actual").text = "x"; verify(!field("cost-save").enabled);
            field("cost-actual").text = "12.50"; snapshot("cost");
            press("cost-save"); finishAction(); pick("campaign-a", "task-a");
            press("cost-record"); finishAction();
            pick("shared", "shared-task");
            press("task-section-comments"); compare(field("comments").count, 2); verify(!field("comment-edit-c2").visible); snapshot("comments");
            press("comment-edit-c1"); compare(field("comment-input").text, "Almost there"); field("comment-input").text = "Almost";
            press("comment-send"); finishAction(); pick("shared", "shared-task"); compare(field("comment-input").text, "");
            press("comment-delete-c1"); finishAction(); pick("shared", "shared-task");
            field("comment-input").text = "Ready"; press("comment-send"); finishAction();
            panel.questlineTaskSection = "steps";
        }
        function test_new_task_shortcut_campaign_buttons_preserve_the_draft() {
            panel.selectQuestlineProject("campaign-b");panel.switchQuestlineTab("Chronicles");
            panel.expanded=false;panel.openQuestlineNewTask();wait(100);
            compare(panel.questlineTab,"Tasks");verify(panel.questlineEditing);
            compare(panel.questlineEditCampaignId,"campaign-b");
            verify(field("campaign-bar").visible);
            compare(campaignButton("campaign-b").backgroundColor,panel.theme.colors.accent);
            compare(field("campaign-buttons").model.map(c=>c.id),["campaign-a","campaign-b"]);
            field("body").text="Work in progress";
            const key=panel.questlineDraftKey;
            mouseClick(campaignButton("campaign-a"));wait(50);
            verify(panel.questlineEditing);compare(panel.questlineDraftKey,key);
            compare(field("body").text,"Work in progress");
            compare(panel.questlineEditCampaignId,"campaign-a");assertCampaign("campaign-a");
            compare(workspace.drafts[key].payload.project_id,"campaign-a");
            compare(campaignButton("campaign-a").backgroundColor,panel.theme.colors.accent);
            panel.expanded=false;panel.open("questline");wait(100);
            verify(panel.questlineEditing);compare(panel.questlineDraftKey,key);
            compare(panel.questlineEditCampaignId,"campaign-a");compare(field("body").text,"Work in progress");
        }
        function test_file_result_creates_an_explicit_task_draft() {
            panel.openTaskFromFile("/tmp/Research notes.txt");wait(100);
            compare(panel.questlineTab,"Tasks");verify(panel.questlineEditing);
            compare(field("title").text,"Research notes.txt");
            compare(field("body").text,"File: /tmp/Research notes.txt");
            compare(panel.questlineFileAttachment,"");
        }
        function test_new_task_from_calendar_prefills_the_due_date() {
            panel.openQuestlineNewTask("", "2026-12-29");wait(100);
            compare(panel.questlineTab,"Tasks");
            verify(panel.questlineEditing);
            compare(field("date").text,"2026-12-29");
            compare(panel.questlineNewTaskDate,"");
        }
        function test_new_task_campaign_buttons_scroll_to_selected_campaign() {
            panel.openQuestlineNewTask();wait(100);
            panel.questline=Object.assign({},panel.questline,{campaigns:panel.questline.campaigns.concat(Array.from({length:35},(_,i)=>({id:"extra-"+i,name:"Project "+String(i).padStart(2,"0"),is_shared:false})))});
            panel.selectQuestlineCampaign("extra-34");wait(100);
            verify(panel.questlineEditing);compare(panel.questlineEditCampaignId,"extra-34");
            const list=field("campaign-buttons");verify(list.contentWidth>list.width);verify(list.contentX>0);
            compare(campaignButton("extra-34").backgroundColor,panel.theme.colors.accent);
        }
        function test_chronicles_follow_campaign_and_reopen_without_stale_selection() {
            panel.questline=Object.assign({},panel.questline,{chronicles:[
                {id:"journal-a",project_id:"campaign-a",title:"2026-10-18",description:"Alpha daily log",campaign:"Alpha",author_username:"Igor"},
                {id:"journal-b",project_id:"campaign-b",title:"2026-10-19",description:"Beta daily log",campaign:"Beta",author_username:""}
            ]});
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineProject("campaign-b");
            mouseClick(field("tabs").itemAt(field("tabs").model.indexOf("Chronicles")));wait(50);
            assertCampaign("campaign-b");compare(panel.questlineSelected.id,"journal-b");
            compare(panel.questlineItems().length,1);
            compare(field("detail-text").text,"Beta daily log");
            mouseClick(campaignButton("campaign-a"));wait(50);
            assertCampaign("campaign-a");compare(panel.questlineTab,"Tasks");
            panel.switchQuestlineTab("Chronicles");wait(50);
            compare(panel.questlineSelected.id,"journal-a");
            panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-b");
            panel.switchQuestlineTab("Chronicles");wait(50);
            assertCampaign("campaign-b");compare(panel.questlineSelected.id,"journal-b");
            panel.expanded=false;panel.open("questline");wait(100);
            compare(panel.questlineTab,"Chronicles");assertCampaign("campaign-b");
            compare(panel.questlineItems().length,0);compare(panel.questlineSelected,null);
            const saved=workspace.snapshot();
            workspace.views=({});workspace.activeTab="Tasks";workspace.selectedProjectId="campaign-a";
            workspace.restore(saved);panel.restoreQuestline(workspace.activeTab);wait(50);
            compare(panel.questlineTab,"Chronicles");assertCampaign("campaign-b");
        }
        function test_chronicle_new_button_preserves_campaign_draft_and_autosaves() {
            panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-b");
            panel.switchQuestlineTab("Chronicles");wait(50);
            const button=field("new-item");verify(button.visible);verify(button.enabled);
            compare(button.label,"+ New chronicle");mouseClick(button);wait(50);
            verify(panel.questlineEditing);compare(panel.questlineEditCampaignId,"campaign-b");
            verify(field("body").activeFocus);
            const key=panel.questlineDraftKey;
            panel.rememberQuestline();verify(!workspace.drafts[key].valid);
            field("body").text="x".repeat(256);panel.rememberQuestline();
            verify(!workspace.drafts[key].valid);
            panel.switchQuestlineTab("Tasks");panel.selectQuestlineProject("campaign-a");
            panel.restoreQuestline("Chronicles",workspace.drafts[key].view);wait(50);
            assertCampaign("campaign-b");compare(field("body").text.length,256);
            field("body").text="Progress on the Beta campaign.";panel.rememberQuestline();
            verify(workspace.drafts[key].valid);
            compare(workspace.drafts[key].payload.action,"create_chronicle");
            compare(workspace.drafts[key].payload.project_id,"campaign-b");
            workspace.flush();tryVerify(()=>!workspace.busy,3000);
            verify(!!workspace.drafts[key].payload.id);
            compare(workspace.drafts[key].payload.action,"update_chronicle");
        }
        function test_chronicle_edit_and_older_binary_controls() {
            panel.questline=Object.assign({},panel.questline,{chronicles:[
                {id:"journal-a",project_id:"campaign-a",title:"2026-10-18",description:"An existing chronicle",campaign:"Alpha",author_username:"Igor"}
            ]});
            panel.selectQuestlineProject("campaign-a");panel.switchQuestlineTab("Chronicles");wait(50);
            const edit=field("edit-item");verify(edit.visible);verify(edit.enabled);
            mouseClick(edit);wait(50);compare(field("body").text,"An existing chronicle");
            compare(panel.questlineDraftPayload().payload.action,"update_chronicle");
            panel.leaveQuestlineEditor();
            panel.questline=Object.assign({},panel.questline,{chronicles_available:false});wait(50);
            verify(!field("new-item").enabled);verify(!field("edit-item").enabled);
        }
        function test_quick_note_in_current_task_project_focuses_body() {
            panel.switchQuestlineTab("Tasks");
            panel.selectQuestlineTaskProject("campaign-b");
            panel.openQuestlineNewScroll();wait(100);
            verify(panel.questlineEditing);
            verify(!panel.questlineQuickScrollPicker);
            compare(panel.questlineTab,"Scrolls");
            compare(panel.questlineEditCampaignId,"campaign-b");
            verify(field("title").text.indexOf("Quick note · ")===0);
            verify(field("body").activeFocus);
            verify(!workspace.drafts[panel.questlineDraftKey].valid);
        }
        function test_quick_note_without_project_picks_then_writes_and_resumes() {
            workspace.selectedProjectId="";
            panel.openQuestlineNewScroll();wait(100);
            verify(panel.questlineQuickScrollPicker);
            verify(!panel.questlineEditing);
            const picker=findChild(panel,"questline-quick-scroll-projects");
            compare(picker.count,2);
            verify(picker.activeFocus);
            keyClick(Qt.Key_Down);keyClick(Qt.Key_Return);wait(100);
            verify(!panel.questlineQuickScrollPicker);
            verify(panel.questlineEditing);
            compare(panel.questlineEditCampaignId,"campaign-b");
            verify(field("body").activeFocus);
            field("body").text="Captured quickly in Beta";
            panel.expanded=false;panel.open("questline");wait(100);
            compare(field("body").text,"Captured quickly in Beta");
            compare(panel.questlineEditCampaignId,"campaign-b");
            tryVerify(()=>workspace.status(panel.questlineDraftKey)==="Autosaved",3000);
        }
        function test_quick_note_preserves_an_unfinished_scroll() {
            panel.switchQuestlineTab("Scrolls");panel.beginQuestlineEdit(null);
            field("body").text="An unfinished note without a title";
            panel.rememberQuestline();
            const previous=panel.questlineDraftKey;
            panel.openQuestlineNewScroll();wait(100);
            verify(panel.questlineDraftKey!==previous);
            compare(workspace.drafts[previous].view.body,"An unfinished note without a title");
            verify(!workspace.drafts[previous].valid);
        }
        function test_quick_note_stale_project_asks_instead_of_silently_choosing() {
            workspace.selectedProjectId="deleted-project";
            panel.openQuestlineNewScroll();wait(100);
            verify(panel.questlineQuickScrollPicker);
            verify(!panel.questlineEditing);
            panel.beginQuestlineQuickScroll("shared");
            verify(panel.questlineQuickScrollPicker);
            verify(!panel.questlineEditing);
        }
        function test_quick_note_waits_for_workspace_and_catalog() {
            workspace.ready=false;workspace.selectedProjectId="campaign-b";
            panel.questlineLoaded=false;
            panel.openQuestlineNewScroll();
            verify(panel.questlinePendingNewScroll);
            tryCompare(panel,"questlineLoaded",true,3000);
            verify(panel.questlinePendingNewScroll);
            workspace.ready=true;wait(100);
            verify(!panel.questlinePendingNewScroll);
            verify(panel.questlineEditing);
            compare(panel.questlineEditCampaignId,"campaign-b");
        }
        function test_scroll_reopens_in_editor_with_cursor_and_latest_text() {
            panel.switchQuestlineTab("Scrolls");
            panel.beginQuestlineEdit(panel.questline.scrolls[0]);
            field("body").text="Still writing\nsecond paragraph";
            field("body").cursorPosition=8;
            panel.expanded=false;
            panel.open("questline");
            wait(100);
            compare(panel.questlineTab,"Scrolls");
            verify(panel.questlineEditing);
            compare(panel.questlineSelected.id,"scroll-a");
            compare(field("body").text,"Still writing\nsecond paragraph");
            compare(field("body").cursorPosition,8);
            tryVerify(()=>workspace.status(panel.questlineDraftKey)==="Autosaved",3000);
            verify(panel.questlineEditing);
        }
        function test_new_scroll_keeps_typing_during_create_and_reopens_without_duplicates() {
            panel.switchQuestlineTab("Scrolls");panel.beginQuestlineEdit(null);
            field("title").text="New scroll";field("body").text="First paragraph";
            panel.rememberQuestline();workspace.flush();
            verify(workspace.busy);
            field("body").text="First and second paragraphs";
            panel.expanded=false;panel.open("questline");wait(100);
            compare(field("body").text,"First and second paragraphs");
            tryVerify(()=>workspace.status(panel.questlineDraftKey)==="Autosaved",4000);
            verify(panel.questlineSelected !== null);
            compare(workspace.drafts[panel.questlineDraftKey].payload.action,"update_scroll");
            compare(workspace.drafts[panel.questlineDraftKey].payload.content,"First and second paragraphs");
        }
        function snapshot(name) {
            const directory=Quickshell.env("SPECTRUM_QUESTLINE_PREVIEWS");
            if(!directory)return;
            wait(250);grabImage(panel.contentItem).save(directory+"/"+name+".png");
        }
        function press(name) {
            const button=field(name);verify(button!==null,name);verify(button.visible && button.enabled,name);
            button.activate();wait(40);
        }
        function finishAction() {
            tryCompare(workspace,"externalActions",1,1000);
            tryCompare(workspace,"externalActions",0,3000);
            wait(150);
        }
        function test_create_a_character_from_the_setup_page() {
            const loaded=panel.questline;
            panel.questline={available:false,installed:true,needs_onboarding:true,profile_management:true,classes:[
                {name:"Arch Accountant",description:"Keeps every coin and every promise accounted for.",passive:"Extra XP from Treasury work."},
                {name:"Code Warlock",description:"Masters of automation who bargain with daemons, scripts and forgotten documentation to bend entire systems to their will.",passive:"Code Warlock passive: +5 XP for scrolls and +15 XP when you open a campaign."},
                {name:"Mind Sage",description:"",passive:""},{name:"Systems Architect",description:"",passive:""},
                {name:"Task Paladin",description:"",passive:""},{name:"Time Chronomancer",description:"",passive:""}]};
            wait(100);
            const create=field("create-character");
            verify(create!==null);verify(!create.enabled);
            field("character-name-input").text="Tester";
            verify(!create.enabled);
            press("class-Code Warlock");
            verify(create.enabled);
            snapshot("create-character");
            press("create-character");
            finishAction();
            panel.questline=loaded;
        }
        function test_campaigns_are_managed_from_the_overview() {
            const loaded=panel.questline;
            panel.questline=Object.assign({},loaded,{profile_management:true,archived_campaigns:[
                {id:"old",name:"Old expedition",completed:1,task_count:12,scroll_count:3}],
                tasks:loaded.tasks.concat([{id:"old-task",project_id:"old",title:"Left behind",campaign:"Old expedition"}])});
            verify(!panel.questlineProjects().some(project=>project.id==="old"));
            panel.switchQuestlineTab("Overview");panel.selectQuestlineProject("campaign-a");
            snapshot("overview");
            const manager=field("campaign-manager");
            press("new-campaign");
            compare(field("campaign-name").text,"");
            verify(!field("campaign-save").enabled);
            field("campaign-name").text="New trail";
            press("campaign-save");finishAction();
            compare(manager.mode,"");
            panel.questline=Object.assign({},panel.questline,{profile_management:true,archived_campaigns:[
                {id:"old",name:"Old expedition",completed:1,task_count:12,scroll_count:3}]});
            panel.selectQuestlineProject("campaign-a");
            press("edit-campaign");
            compare(field("campaign-name").text,"Alpha");
            press("campaign-archive");
            snapshot("campaign-form");
            panel.selectQuestlineProject("campaign-b");
            compare(manager.mode,"");
            press("open-archived");
            press("archived-delete-old");
            snapshot("archived");
            press("archived-confirm-old");finishAction();
            compare(manager.mode,"");
            panel.selectQuestlineProject("shared");
            verify(!field("edit-campaign").visible);
        }
        function test_create_and_delete_accounts() {
            panel.questline=Object.assign({},panel.questline,{profile_management:true,accounts:[
                {id:"bank",campaign_id:"campaign-a",name:"My bank",kind:"Spending",is_default:false,balance_minor:60000,currency_code:"MXN",version:4}]});
            panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-a");wait(100);
            press("account-edit-new");
            verify(!field("account-save-new").enabled);
            field("account-name-new").text="Cash box";field("account-name-new").textEdited();
            field("account-edit-new").parent.kind="Savings";snapshot("new-savings");field("account-edit-new").parent.kind="Spending";
            snapshot("new-account");
            press("account-save-new");finishAction();
            panel.questline=Object.assign({},panel.questline,{profile_management:true,accounts:[
                {id:"bank",campaign_id:"campaign-a",name:"My bank",kind:"Spending",is_default:false,balance_minor:0,currency_code:"MXN",version:4}]});
            wait(100);
            press("account-edit-bank");
            compare(field("account-name-bank").text,"My bank");
            press("account-delete-bank");
            compare(workspace.externalActions,0);
            press("account-delete-bank");finishAction();
        }
        function test_choose_a_specialization() {
            panel.questline=Object.assign({},panel.questline,{profile_management:true,hero:{username:"Tester",class:"Code Warlock",level:12,xp:10,xp_next_level:900,
                title:"Script Adept",description:"Masters of automation.",passive:"Extra XP.",powers:[],
                specializations:[{name:"Automation Mage",description:"+10% XP from Note Creation"},{name:"System Weaver",description:"+10% XP from Project Completion"},{name:"Bug Hunter",description:"+10% XP from Task Completion"}]}});
            panel.switchQuestlineTab("Hero");
            tryVerify(()=>!!field("choose-specialization"));
            wait(150);
            verify(!field("choose-specialization").enabled);
            press("postpone-specialization");press("open-specialization");
            const card=field("specialization-Bug Hunter");verify(card!==null);
            mouseClick(card);wait(50);
            snapshot("specialization");
            press("choose-specialization");finishAction();
        }
        function test_entry_savings_settings_and_separate_currency_totals() {
            try {
            panel.questline=Object.assign({},panel.questline,{
                savings_accounts_available:true,profile_management:true,
                accounts:[{id:"checking",campaign_id:"campaign-a",name:"My bank",kind:"Spending",is_default:false,balance_minor:60000,currency_code:"MXN",version:1},
                          {id:"investment",campaign_id:"campaign-a",name:"My investment",kind:"Savings",is_default:false,balance_minor:30000,currency_code:"MXN",version:1,savings_status:"Invested",interest_rate_bps:1200,interest_period:"Annual"},
                          {id:"reserve",campaign_id:"campaign-a",name:"Emergency fund",kind:"Savings",is_default:false,balance_minor:10000,currency_code:"MXN",version:1,savings_status:"Available",interest_rate_bps:100,interest_period:"Monthly"},
                          {id:"empty-custom",campaign_id:"campaign-a",name:"New bank",kind:"Spending",is_default:false,balance_minor:0,currency_code:"MXN",version:1}],
                entries:[{id:"income",title:"Income",campaign:"Alpha",campaign_id:"campaign-a",currency_code:"MXN",entry_type:"Income",status:"Paid",amount_minor:100000},
                         {id:"commitment",title:"Commitment",campaign:"Alpha",campaign_id:"campaign-a",currency_code:"MXN",entry_type:"Expense",status:"Approved",amount_minor:5000}]
            });
            panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-a");wait(100);
            const summary=field("treasury-summary");verify(summary!==null);
            const totals=summary.model[0];
            compare(totals.available,55000);compare(totals.saved,40000);compare(totals.invested,30000);compare(totals.liquidSavings,10000);
            const preview=Quickshell.env("SPECTRUM_QUESTLINE_SAVINGS_PREVIEW");
            if(preview) grabImage(panel.contentItem).save(preview);
            const settings=field("account-edit-investment");verify(settings!==null);
            settings.forceActiveFocus();wait(40);mouseClick(settings);wait(40);
            const status=field("savings-status-investment");status.forceActiveFocus();keyClick(Qt.Key_Home);
            const rate=field("savings-rate-investment");rate.forceActiveFocus();keyClick(Qt.Key_A,Qt.ControlModifier);keyClick(Qt.Key_1);keyClick(Qt.Key_Period);keyClick(Qt.Key_5);keyClick(Qt.Key_0);
            const period=field("savings-period-investment");period.forceActiveFocus();keyClick(Qt.Key_Home);
            const save=field("account-save-investment");verify(save.enabled);
            save.forceActiveFocus();wait(40);
            if(preview) grabImage(panel.contentItem).save(preview.replace(".png","-settings.png"));
            mouseClick(save);
            tryCompare(workspace,"externalActions",1,1000);
            tryCompare(workspace,"externalActions",0,3000);
            wait(150);
            panel.questline=Object.assign({},panel.questline,{accounts:[],entries:[]});
            } catch(e) {console.warn("Savings test",e.message,String(e.stack));throw e;}
        }
        function test_entry_treasury_full_form_payload_and_draft_restoration() {
            workspace.blocked=true;
            try {
                panel.questline=Object.assign({},panel.questline,{
                    treasury_fields_available:true,
                    accounts:[{id:"default-spending",campaign_id:"campaign-a",name:"Spending",is_default:true,balance_minor:0},
                              {id:"default-savings",campaign_id:"campaign-a",name:"Savings",is_default:true,balance_minor:0},
                              {id:"cash-a",campaign_id:"campaign-a",name:"Cash",is_default:false,balance_minor:0},
                              {id:"savings-a",campaign_id:"campaign-a",name:"Savings",balance_minor:0}],
                    categories:[{id:"transfer-a",campaign_id:"campaign-a",entry_type:"Transfer",name:"Internal Transfer"}]
                });
                panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-a");panel.beginQuestlineEdit(null);
                panel.questlineEntryType="Transfer";
                panel.questlineEntryFields={account_id:"cash-a",category_id:"transfer-a",transfer_account_id:"savings-a",
                    related_task_id:"task-a",entry_date:"2026-10-21",due_date:"2026-10-22",payment_date:"2026-10-21",
                    vendor_source:"Bank",notes:"Transfer notes",description:"Reserve",attachment_ref:"receipt.pdf",
                    recurrence:"Custom",custom_recurrence:"Every six weeks"};
                field("title").text="Treasury transfer";field("amount").text="45.50";
                panel.rememberQuestline();wait(60);
                verify(panel.questlineDraftPayload().valid);
                const payload=panel.questlineDraftPayload().payload;
                panel.questlineSelected={id:"saved-transfer"};
                verify(panel.questlineDraftPayload().valid);
                panel.questlineSelected=null;
                compare(payload.amount_minor,4550);compare(payload.transfer_account_id,"savings-a");
                compare(payload.account_id,"cash-a");compare(payload.category_id,"transfer-a");
                compare(payload.notes,"Transfer notes");compare(payload.recurrence,"Custom");
                const source=field("entry-account_id");const destination=field("entry-transfer_account_id");
                verify(source!==null,"Account selector missing");verify(destination!==null,"Destination selector missing");verify(destination.visible,"Destination selector hidden");
                verify(source.model.some(item=>item.id==="cash-a"));
                verify(!destination.model.some(item=>item.id==="cash-a"));
                compare(source.model.length,3);
                source.forceActiveFocus();keyClick(Qt.Key_End);wait(40);
                compare(panel.questlineEntryFields.account_id,"savings-a");
                source.forceActiveFocus();keyClick(Qt.Key_Home);keyClick(Qt.Key_Down);wait(40);
                compare(panel.questlineEntryFields.account_id,"cash-a");
                panel.rememberQuestline();
                const preview=Quickshell.env("SPECTRUM_QUESTLINE_TREASURY_PREVIEW");
                if(preview) grabImage(panel.contentItem).save(preview);
                const editor=field("entry-editor");
                verify(editor.contentHeight>editor.height);
                const notes=field("entry-notes");
                notes.forceActiveFocus();wait(40);
                verify(notes.mapToItem(editor,0,0).y>=0);
                verify(notes.mapToItem(editor,0,notes.height).y<=editor.height+1);
                if(preview) grabImage(panel.contentItem).save(preview.replace(".png","-scrolled.png"));
                panel.expanded=false;panel.open("questline");wait(100);
                compare(panel.questlineEntryFields,payloadToFields(payload));
                compare(panel.questlineDraftPayload().payload.transfer_account_id,"savings-a");
                panel.questlineEntryFields=Object.assign({},panel.questlineEntryFields,{transfer_account_id:"cash-a"});
                verify(!panel.questlineDraftPayload().valid);
                panel.questlineEntryFields=Object.assign({},panel.questlineEntryFields,{transfer_account_id:"savings-a",due_date:"2026-02-31"});
                verify(!panel.questlineDraftPayload().valid);
            } catch(e) {console.warn("Treasury test",e.message,String(e.stack));throw e;}
            finally {workspace.drafts=({});workspace.blocked=false;panel.questline=Object.assign({},panel.questline,{treasury_fields_available:true});}
        }
        function payloadToFields(payload) {
            const fields={};
            for(const key of Object.keys(panel.questlineEntryFields)) fields[key]=payload[key];
            return fields;
        }
        function test_entry_treasury_edit_keeps_fields_and_type_change_resets_category() {
            workspace.blocked=true;
            try {
                panel.switchQuestlineTab("Treasury");panel.selectQuestlineProject("campaign-a");
                panel.beginQuestlineEdit({id:"entry-full",campaign_id:"campaign-a",title:"Existing",amount_minor:100,
                    entry_type:"Income",status:"Approved",account_id:"cash-a",category_id:"salary-a",
                    notes:"Original note",description:"Original description",created_at:"2026-09-10T12:00:00Z",recurrence:"Monthly"});
                compare(panel.questlineEntryFields.account_id,"cash-a");
                compare(panel.questlineEntryFields.category_id,"salary-a");
                compare(panel.questlineEntryFields.notes,"Original note");
                compare(panel.questlineEntryFields.entry_date,"2026-09-10");
                panel.questlineEntryType="Expense";
                compare(panel.questlineEntryFields.category_id,"");
                compare(panel.questlineEntryFields.account_id,"cash-a");
                panel.questline.treasury_fields_available=false;
                verify(!panel.questlineDraftPayload().valid);
            } catch(e) {console.warn("Treasury test",e.message,String(e.stack));throw e;}
            finally {workspace.drafts=({});workspace.blocked=false;panel.questline=Object.assign({},panel.questline,{treasury_fields_available:true});}
        }
        function test_tabs_restore_task_step_and_incomplete_treasury() {
            panel.switchQuestlineTab("Tasks");
            panel.beginQuestlineEdit(panel.questline.tasks[0]);
            field("body").text="Task work in progress";
            panel.switchQuestlineTab("Treasury");panel.beginQuestlineEdit(null);
            field("title").text="Hotel";field("amount").text="12.";
            panel.expanded=false;panel.open("questline");wait(100);
            compare(panel.questlineTab,"Treasury");
            compare(field("amount").text,"12.");
            verify(panel.questlineEditing);
            verify(workspace.status(panel.questlineDraftKey).indexOf("Draft kept")===0);
            verify(!workspace.drafts[panel.questlineDraftKey].valid);
            panel.switchQuestlineTab("Tasks");wait(30);
            compare(field("body").text,"Task work in progress");
            compare(panel.questlineSelected.id,"task-a");
            panel.leaveQuestlineEditor();
            panel.beginQuestlineStepEdit(panel.questline.steps[0]);
            field("title").text="Step work in progress";
            panel.expanded=false;panel.open("questline");wait(100);
            compare(panel.questlineStepParent.id,"task-a");
            compare(panel.questlineStepSelected.id,"step-a");
            compare(field("title").text,"Step work in progress");
        }
        function test_sidequest_options_and_focus_preferences_resume() {
            panel.switchQuestlineTab("Sidequests");panel.beginQuestlineEdit(panel.questline.sidequests[0]);
            panel.questlineSidequestFrequency="Weekly";panel.questlineSidequestReward=35;
            panel.switchQuestlineTab("Focus");
            const focus = findChild(panel,"questline-focus");
            focus.projectId="campaign-a";focus.taskId="task-a";focus.duration=45;focus.soundscape="Rain Sounds";
            panel.expanded=false;panel.open("questline");wait(80);
            compare(panel.questlineTab,"Focus");
            compare(focus.duration,45);compare(focus.soundscape,"Rain Sounds");compare(focus.taskId,"task-a");
            panel.switchQuestlineTab("Sidequests");wait(30);
            verify(panel.questlineEditing);
            compare(panel.questlineSidequestFrequency,"Weekly");
            compare(panel.questlineSidequestReward,35);
        }
        function cleanup() {
if (qtest_results.failed) console.log("Failed test:",qtest_results.functionName);panel.expanded=false;tryCompare(workspace,"busy",false,3000);wait(300);}
    }
}
