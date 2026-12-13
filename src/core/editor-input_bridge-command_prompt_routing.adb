with Editor.Command_Ids; use Editor.Command_Ids;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Buffers;
with Editor.Executor;
with Editor.File_Tree;
with Editor.File_Tree_View;
with Editor.Guided_Prompts;
with Editor.Render_Cache;
with Editor.Localization;

package body Editor.Input_Bridge.Command_Prompt_Routing is

   use type Editor.Command_Ids.Command_Id;
   use type Editor.File_Tree.File_Tree_Node_Id;

   function Command_Starts_Guided_Prompt
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_Project
            | Editor.Command_Ids.Command_Switch_Project
            | Editor.Command_Ids.Command_Restore_Workspace_State
            | Editor.Command_Ids.Command_Save_Workspace_State
            | Editor.Command_Ids.Command_Run_Project_Search
            | Editor.Command_Ids.Command_Run_Project_Search_From_Bar
            | Editor.Command_Ids.Command_Project_Search_Replace_Preview
            | Editor.Command_Ids.Command_Keybindings_Assign_Selected
            | Editor.Command_Ids.Command_File_Tree_Create_File
            | Editor.Command_Ids.Command_File_Tree_Create_Directory
            | Editor.Command_Ids.Command_File_Tree_Rename_Selected
            | Editor.Command_Ids.Command_Rename_Symbol_Preview
            | Editor.Command_Ids.Command_Rename_Symbol_Apply
            | Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_File_Tree_Delete_Selected
            | Editor.Command_Ids.Command_Project_Search_Replace_All_Included
            | Editor.Command_Ids.Command_Reset_Settings_To_Defaults
            | Editor.Command_Ids.Command_Configuration_Reset_Settings
            | Editor.Command_Ids.Command_Configuration_Reset_Keybindings
            | Editor.Command_Ids.Command_Configuration_Reset_Workspace
            | Editor.Command_Ids.Command_Configuration_Reset_Recent_Projects
            | Editor.Command_Ids.Command_Configuration_Reset_All
            | Editor.Command_Ids.Command_Keybindings_Reset_To_Defaults
            | Editor.Command_Ids.Command_Clear_Workspace_State
            | Editor.Command_Ids.Command_Close_Project
            | Editor.Command_Ids.Command_Clear_Project
            | Editor.Command_Ids.Command_Clear_Recent_Projects
            | Editor.Command_Ids.Command_Close_All_Buffers
            | Editor.Command_Ids.Command_Close_All_Clean_Buffers
            | Editor.Command_Ids.Command_Close_Other_Buffers
            | Editor.Command_Ids.Command_Diagnostics_Clear =>
            return True;
         when others =>
            return False;
      end case;
   end Command_Starts_Guided_Prompt;

   function Command_Starts_Confirmation_Prompt
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_File_Tree_Delete_Selected
            | Editor.Command_Ids.Command_Project_Search_Replace_All_Included
            | Editor.Command_Ids.Command_Reset_Settings_To_Defaults
            | Editor.Command_Ids.Command_Configuration_Reset_Settings
            | Editor.Command_Ids.Command_Configuration_Reset_Keybindings
            | Editor.Command_Ids.Command_Configuration_Reset_Workspace
            | Editor.Command_Ids.Command_Configuration_Reset_Recent_Projects
            | Editor.Command_Ids.Command_Configuration_Reset_All
            | Editor.Command_Ids.Command_Keybindings_Reset_To_Defaults
            | Editor.Command_Ids.Command_Clear_Workspace_State
            | Editor.Command_Ids.Command_Close_Project
            | Editor.Command_Ids.Command_Clear_Project
            | Editor.Command_Ids.Command_Clear_Recent_Projects
            | Editor.Command_Ids.Command_Close_Active_Buffer
            | Editor.Command_Ids.Command_Close_All_Buffers
            | Editor.Command_Ids.Command_Close_All_Clean_Buffers
            | Editor.Command_Ids.Command_Close_Other_Buffers
            | Editor.Command_Ids.Command_Diagnostics_Clear =>
            return True;
         when others =>
            return False;
      end case;
   end Command_Starts_Confirmation_Prompt;

   procedure Start_Guided_Prompt_For_Command
     (S           : in out Editor.State.State_Type;
      Id          : Editor.Command_Ids.Command_Id;
      Report_Info : not null access procedure (Text : String))
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_Project =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Project_Open_Prompt,
               Id,
               Localization.Text ("ui.open_project"),
               Localization.Text ("ui.enter_project_path"),
               Localization.Text ("ui.project"),
               Previous_Focus => "editor",
               Confirm_Label => Localization.Text ("ui.prompt_routing.open"),
               Lifecycle_Command => True);
            Report_Info (Localization.Text ("ui.enter_project_path"));
         when Editor.Command_Ids.Command_Switch_Project =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Project_Switch_Prompt,
               Id,
               Localization.Text ("ui.switch_project"),
               Localization.Text ("ui.enter_target_project_path"),
               Localization.Text ("ui.project"),
               Previous_Focus => "editor",
               Confirm_Label => Localization.Text ("ui.prompt_routing.switch"),
               Lifecycle_Command => True);
            Report_Info (Localization.Text ("ui.enter_project_path"));
         when Editor.Command_Ids.Command_Restore_Workspace_State =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Workspace_Load_Prompt,
               Id,
               Localization.Text ("ui.load_workspace"),
               Localization.Text ("ui.enter_workspace_path_or_reference"),
               Localization.Text ("ui.workspace"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.load"),
               Lifecycle_Command => True);
            Report_Info (Localization.Text ("ui.enter_workspace_path"));
         when Editor.Command_Ids.Command_Save_Workspace_State =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Workspace_Save_Prompt,
               Id,
               Localization.Text ("ui.save_workspace"),
               Localization.Text ("ui.enter_workspace_path_or_confirm_the_default_workspace_target"),
               Localization.Text ("ui.workspace"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.save"));
            Report_Info (Localization.Text ("ui.enter_workspace_path"));
         when Editor.Command_Ids.Command_Run_Project_Search
            | Editor.Command_Ids.Command_Run_Project_Search_From_Bar =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Search_Query_Prompt,
               Id,
               Localization.Text ("ui.project_search"),
               Localization.Text ("ui.enter_search_text"),
               Localization.Text ("ui.project_search"),
               Confirm_Label => Localization.Text ("ui.search"));
            Report_Info (Localization.Text ("ui.enter_search_text"));
         when Editor.Command_Ids.Command_Project_Search_Replace_Preview =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Replace_Text_Prompt,
               Id,
               Localization.Text ("ui.replacement_text"),
               Localization.Text ("ui.enter_replacement_text_for_the_current_project_search"),
               Localization.Text ("ui.project_search_replace"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.preview"));
            Report_Info (Localization.Text ("ui.enter_replacement_text"));
         when Editor.Command_Ids.Command_Keybindings_Assign_Selected =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Keybinding_Capture_Prompt,
               Id,
               Localization.Text ("ui.assign_keybinding"),
               Localization.Text ("ui.press_one_key_chord_to_assign_to_the_selected_bindable_comma"),
               Localization.Text ("ui.keybindings"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.assign"));
            Report_Info (Localization.Text ("ui.press_keybinding_chord"));
         when Editor.Command_Ids.Command_File_Tree_Create_File =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.File_Tree_Create_File_Prompt,
               Id,
               Localization.Text ("ui.create_file"),
               Localization.Text ("ui.enter_a_file_name_or_project_relative_path_inside_the_active"),
               Localization.Text ("ui.file_tree"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.create"));
            Report_Info (Localization.Text ("ui.enter_file_name"));
         when Editor.Command_Ids.Command_File_Tree_Create_Directory =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.File_Tree_Create_Directory_Prompt,
               Id,
               Localization.Text ("ui.create_directory"),
               Localization.Text ("ui.enter_a_directory_name_or_project_relative_path_inside_the_a"),
               Localization.Text ("ui.file_tree"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.create"));
            Report_Info (Localization.Text ("ui.enter_directory_name"));
         when Editor.Command_Ids.Command_File_Tree_Rename_Selected =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.File_Tree_Rename_Prompt,
               Id,
               Localization.Text ("ui.rename_file_or_directory"),
               Localization.Text ("ui.enter_a_new_name_for_the_selected_file_or_directory"),
               Localization.Text ("ui.file_tree"),
               Confirm_Label => Localization.Text ("ui.prompt_routing.rename"));
            declare
               Selected_Row : constant Natural :=
                 Editor.File_Tree_View.Selected_Row_Index (S.Surface.File_Tree_View);
               Found       : Boolean := False;
               Node_Id     : Editor.File_Tree.File_Tree_Node_Id :=
                 Editor.File_Tree.No_File_Tree_Node;
               Summary     : Editor.File_Tree.File_Tree_Node_Summary;
            begin
               if Selected_Row > 0 then
                  Node_Id := Editor.File_Tree_View.Node_For_Row
                    (S.Surface.File_Tree, Selected_Row, Found);
               end if;

               if Found and then Node_Id /= Editor.File_Tree.No_File_Tree_Node then
                  Summary := Editor.File_Tree.Node (S.Surface.File_Tree, Node_Id);
                  Editor.Guided_Prompts.Update_Input
                    (S.Workflow.Guided_Prompt, To_String (Summary.Name));
               end if;
            end;
            Report_Info (Localization.Text ("ui.enter_new_name"));
         when Editor.Command_Ids.Command_Rename_Symbol_Preview
            | Editor.Command_Ids.Command_Rename_Symbol_Apply =>
            declare
               Symbol : constant String :=
                 Editor.Executor.Current_Semantic_Symbol_Name (S);
            begin
               Editor.Guided_Prompts.Start
                 (S.Workflow.Guided_Prompt,
                  Editor.Guided_Prompts.Semantic_Rename_Prompt,
                  Id,
                  Localization.Text ("ui.rename_symbol"),
                  Localization.Text ("ui.enter_the_new_ada_identifier_for_the_selected_symbol"),
                  Localization.Text ("ui.ada_semantics"),
                  Confirm_Label =>
                    (if Id = Editor.Command_Ids.Command_Rename_Symbol_Apply
                     then Localization.Text ("ui.prompt_routing.rename")
                     else Localization.Text ("ui.prompt_routing.preview")));
               if Symbol'Length > 0 then
                  Editor.Guided_Prompts.Update_Input (S.Workflow.Guided_Prompt, Symbol);
               end if;
            end;
            Report_Info (Localization.Text ("ui.enter_new_symbol_name"));
         when Editor.Command_Ids.Command_File_Tree_Delete_Selected =>
            declare
               Selected_Row : constant Natural :=
                 Editor.File_Tree_View.Selected_Row_Index (S.Surface.File_Tree_View);
               Found       : Boolean := False;
               Node_Id     : Editor.File_Tree.File_Tree_Node_Id :=
                 Editor.File_Tree.No_File_Tree_Node;
               Summary     : Editor.File_Tree.File_Tree_Node_Summary;
               Question    : Unbounded_String :=
                 To_Unbounded_String (Localization.Text ("ui.prompt_routing.confirm_delete_selected_item"));
               Impact      : Unbounded_String := Null_Unbounded_String;
            begin
               if Selected_Row > 0 then
                  Node_Id := Editor.File_Tree_View.Node_For_Row
                    (S.Surface.File_Tree, Selected_Row, Found);
               end if;

               if Found and then Node_Id /= Editor.File_Tree.No_File_Tree_Node then
                  Summary := Editor.File_Tree.Node (S.Surface.File_Tree, Node_Id);
                  Question := To_Unbounded_String
                    (Localization.Text
                       ((case Summary.Kind is
                           when Editor.File_Tree.Directory_Node => "ui.prompt_routing.confirm_delete_directory",
                           when Editor.File_Tree.File_Node => "ui.prompt_routing.confirm_delete_file"),
                        "path", To_String (Summary.Absolute_Path)));
                  if Editor.Buffers.Global_Has_Dirty_File_Under_Path
                    (To_String (Summary.Absolute_Path))
                  then
                     Impact := To_Unbounded_String
                       (" " & Localization.Text ("ui.prompt_routing.dirty_buffers_block_deletion"));
                  elsif Editor.Buffers.Global_Has_File_Under_Path
                    (To_String (Summary.Absolute_Path))
                  then
                     Impact := To_Unbounded_String
                       (" " & Localization.Text ("ui.prompt_routing.clean_buffers_will_close"));
                  end if;
               end if;

               Editor.Guided_Prompts.Start
                 (S.Workflow.Guided_Prompt,
                  Editor.Guided_Prompts.Confirmation_Prompt,
                  Id,
                  Localization.Text ("ui.delete_file_or_directory"),
                  To_String (Question) & To_String (Impact),
                  Localization.Text ("ui.file_tree"),
                  Confirm_Label => Localization.Text ("ui.prompt_routing.delete"),
                  Requires_Confirmation => True,
                  Destructive => True,
                  Affected_Count => 1);
               Report_Info (Localization.Text ("ui.confirmation_required_sentence"));
            end;
         when Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_Project_Search_Replace_All_Included
            | Editor.Command_Ids.Command_Reset_Settings_To_Defaults
            | Editor.Command_Ids.Command_Configuration_Reset_Settings
            | Editor.Command_Ids.Command_Configuration_Reset_Keybindings
            | Editor.Command_Ids.Command_Configuration_Reset_Workspace
            | Editor.Command_Ids.Command_Configuration_Reset_Recent_Projects
            | Editor.Command_Ids.Command_Configuration_Reset_All
            | Editor.Command_Ids.Command_Keybindings_Reset_To_Defaults
            | Editor.Command_Ids.Command_Clear_Workspace_State
            | Editor.Command_Ids.Command_Close_Project
            | Editor.Command_Ids.Command_Clear_Project
            | Editor.Command_Ids.Command_Clear_Recent_Projects
            | Editor.Command_Ids.Command_Close_All_Buffers
            | Editor.Command_Ids.Command_Close_All_Clean_Buffers
            | Editor.Command_Ids.Command_Close_Other_Buffers
            | Editor.Command_Ids.Command_Diagnostics_Clear =>
            Editor.Guided_Prompts.Start
              (S.Workflow.Guided_Prompt,
               Editor.Guided_Prompts.Confirmation_Prompt,
               Id,
               Localization.Text ("ui.confirm_action"),
               Localization.Text ("ui.confirm_the_pending_action"),
               Localization.Text ("ui.confirmation"),
               Confirm_Label => Localization.Text ("ui.confirm"),
               Requires_Confirmation => True,
               Destructive => True,
               Lifecycle_Command => True,
               Affected_Count => 1);
            Report_Info (Localization.Text ("ui.confirmation_required_sentence"));
         when others =>
            null;
      end case;

      Editor.Render_Cache.Invalidate_All;
   end Start_Guided_Prompt_For_Command;

end Editor.Input_Bridge.Command_Prompt_Routing;
