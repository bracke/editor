with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Guikit.Draw;
with Editor.Command_Palette;
with Editor.Diagnostics;
with Editor.File_Tree;
with Editor.Lifecycle_Guidance;
with Editor.Recent_Projects;
with Editor.Render_Model;
with Editor.Startup_Readiness;
with Editor.Buffers;
with Editor.Build_Result_Summary;
with Editor.Build_UI;
with Editor.Contextual_Help;
with Editor.Feature_Panel;
with Editor.Focus_Management;
with Editor.History;
with Editor.Layout;
with Editor.Line_Numbers;
with Editor.Messages;
with Editor.Outline;
with Editor.Overlay_Focus;
with Editor.Panel_Focus;
with Editor.Panels;
with Editor.Pending_Transition_Bar.Surface_Rendering;
with Editor.Pending_Transitions;
with Editor.Problems.Surface_Rendering;
with Editor.Project;
with Editor.Project_Search;
with Editor.Quick_Open;
with Editor.Render_Packet.Render_Context;
with Editor.Search;
with Editor.Search_Results.Surface_Rendering;
with Editor.State;
with Editor.Status_Bar;
with Editor.Status_Bar.Surface_Rendering;
with Editor.Terminal_Tasks.Surface_Rendering;
with Editor.View;
with Editor.Workspace_Persistence;
with Editor.Localization;

package body Editor.Render_Packet.Panel_Surfaces is

   use type Editor.Search.Search_Match_Index;
   use type Editor.Build_UI.Public_Build_UI_Validation_Status;
   use type Editor.File_Tree.File_Tree_Scan_Status;
   use type Editor.Outline.Outline_Source_Class;
   use type Editor.Panels.Bottom_Panel_Content;
   use type Editor.Project_Search.Project_Replace_Preview_Status;
   use type Editor.Quick_Open.Quick_Open_File_Kind_Filter;

   procedure Render
     (Packet : in out Render_Packet;
      Context : Editor.Render_Packet.Render_Context.Context)
   is
      Snap   : Editor.Render_Model.Render_Snapshot renames Context.Snap;
      S      : Editor.State.State_Type renames Context.State;
      Layout : Editor.Layout.Layout_Config renames Context.Layout;
      Cell_W : Positive renames Context.Cell_W;
      Cell_H : Positive renames Context.Cell_H;
      Line_Number_Config : Editor.Line_Numbers.Line_Number_Config renames Context.Line_Number_Config;
      Out_Packet : Render_Packet renames Packet;
      function Line_Mode_Text return String is
      begin
         case Line_Number_Config.Mode is
            when Editor.Line_Numbers.Absolute_Line_Numbers =>
               return Localization.Text ("ui.absolute_lines");
            when Editor.Line_Numbers.Relative_Line_Numbers =>
               return Localization.Text ("ui.relative_lines");
            when Editor.Line_Numbers.Hybrid_Line_Numbers =>
               return Localization.Text ("ui.hybrid_lines");
         end case;
      end Line_Mode_Text;

      function Severity_Label
        (Severity : Editor.Messages.Message_Severity) return String
      is
      begin
         case Severity is
            --  Severity tokens the status bar classifies, not words it shows.
            when Editor.Messages.Info_Message =>
               return Localization.Text ("ui.info_2");
            when Editor.Messages.Success_Message =>
               return Localization.Text ("ui.ok");
            when Editor.Messages.Warning_Message =>
               return Localization.Text ("ui.warn");
            when Editor.Messages.Error_Message =>
               return Localization.Text ("ui.error_2");
         end case;
      end Severity_Label;

      function Focus_Owner
        return Editor.Focus_Management.Focus_Owner
      is
      begin
         case Snap.Active_Overlay is
            when Editor.Overlay_Focus.Command_Palette_Overlay =>
               return Editor.Focus_Management.Focus_Command_Palette;
            when Editor.Overlay_Focus.Quick_Open_Overlay =>
               return Editor.Focus_Management.Focus_Quick_Open;
            when Editor.Overlay_Focus.Project_Search_Bar_Overlay =>
               return Editor.Focus_Management.Focus_Project_Search_Query;
            when Editor.Overlay_Focus.Buffer_Switcher_Overlay =>
               return Editor.Focus_Management.Focus_Buffer_List;
            when Editor.Overlay_Focus.Active_Find_Prompt_Overlay
               | Editor.Overlay_Focus.Go_To_Line_Overlay
               | Editor.Overlay_Focus.File_Target_Prompt_Overlay =>
               return Editor.Focus_Management.Focus_Workspace_Prompt;
            when Editor.Overlay_Focus.No_Overlay =>
               null;
         end case;

         if Snap.Feature_Panel_Focused then
            case Snap.Active_Feature is
               when Editor.Feature_Panel.Outline_Feature =>
                  return Editor.Focus_Management.Focus_Outline;
               when Editor.Feature_Panel.Diagnostics_Feature =>
                  return Editor.Focus_Management.Focus_Diagnostics;
               when Editor.Feature_Panel.Search_Results_Feature =>
                  return Editor.Focus_Management.Focus_Project_Search_Results;
               when others =>
                  return Editor.Focus_Management.Focus_Project_Search_Results;
            end case;
         end if;

         case Snap.Panel_Focus_Target is
            when Editor.Panel_Focus.Editor_Text_Focus =>
               return Editor.Focus_Management.Focus_Editor;
            when Editor.Panel_Focus.File_Tree_Focus =>
               return Editor.Focus_Management.Focus_File_Tree;
            when Editor.Panel_Focus.Bottom_Panel_Focus =>
               case Snap.Bottom_Focus_Content is
                  when Editor.Panel_Focus.Search_Results_Focus =>
                     return Editor.Focus_Management.Focus_Project_Search_Results;
                  when Editor.Panel_Focus.Problems_Focus =>
                     return Editor.Focus_Management.Focus_Diagnostics;
                  when Editor.Panel_Focus.No_Bottom_Focus =>
                     return Editor.Focus_Management.Focus_None;
               end case;
         end case;
      end Focus_Owner;

      function Focus_Label return String is
      begin
         --  status focus text is a projection of the same
         --  effective focus-owner model that input routing uses.  Render
         --  observes the snapshot/state only; it never repairs or changes
         --  focus while producing this label.
         return Editor.Focus_Management.Focus_Owner_Label (Focus_Owner);
      end Focus_Label;

      function Active_Panel_Label return String is
      begin
         return Editor.Focus_Management.Active_Panel_Label (Focus_Owner);
      end Active_Panel_Label;

      function Input_Mode_Label return String is
      begin
         return Editor.Focus_Management.Input_Mode_Label (Focus_Owner);
      end Input_Mode_Label;

      function Is_Restore_Feedback
        (Shown : String) return Boolean
      is
         --  The message's English, whatever language it is shown in.
         Text : constant String := Localization.English_Of (Shown);
      begin
         return Text = "Workspace restored."
           or else Text = "Workspace restored with missing entries skipped."
           or else
             (Text'Length >= 24
              and then Text (Text'First .. Text'First + 23) =
                "Workspace state restored")
           or else
             (Text'Length >= 34
              and then Text (Text'First .. Text'First + 33) =
                "Workspace state partially restored");
      end Is_Restore_Feedback;


      function File_Label return String
      is
      begin
         if not Editor.State.Has_Active_Buffer (S) then
            return Localization.Text ("ui.no_active_buffer_sentence");
         elsif S.Buffer_Lifecycle.File_Info.Has_Path then
            if Editor.Project.Has_Project (S.Project_Runtime.Project)
              and then Editor.Project.Is_Under_Project
                (S.Project_Runtime.Project, To_String (S.Buffer_Lifecycle.File_Info.Path))
            then
               return Editor.Project.Relative_Path
                 (S.Project_Runtime.Project, To_String (S.Buffer_Lifecycle.File_Info.Path));
            else
               return To_String (S.Buffer_Lifecycle.File_Info.Display_Name);
            end if;
         elsif Length (S.Buffer_Lifecycle.File_Info.Display_Name) > 0 then
            return To_String (S.Buffer_Lifecycle.File_Info.Display_Name);
         else
            return Localization.Text ("ui.untitled");
         end if;
      end File_Label;

      function Buffer_Kind_Label return String
      is
      begin
         if not Editor.State.Has_Active_Buffer (S) then
            return Localization.Text ("ui.no_buffer");
         elsif S.Buffer_Lifecycle.File_Info.Has_Path then
            if Editor.Project.Has_Project (S.Project_Runtime.Project)
              and then not Editor.Project.Is_Under_Project
                (S.Project_Runtime.Project, To_String (S.Buffer_Lifecycle.File_Info.Path))
            then
               return Localization.Text ("ui.file_backed_outside_project");
            else
               return Localization.Text ("ui.file_backed");
            end if;
         else
            return Localization.Text ("ui.scratch");
         end if;
      end Buffer_Kind_Label;

      function File_State_Label return String
      is
      begin
         if not Editor.State.Has_Active_Buffer (S) then
            return Localization.Text ("ui.unavailable");
         elsif S.Buffer_Lifecycle.File_Conflict_Prompt_Active then
            return Localization.Text ("ui.conflict_pending");
         elsif S.Buffer_Lifecycle.File_Info.Missing_Target_Surfaced then
            return Localization.Text ("ui.missing_on_disk");
         elsif S.Buffer_Lifecycle.File_Info.External_Change_Surfaced and then S.Buffer_Lifecycle.File_Info.Dirty then
            return Localization.Text ("ui.conflict_pending");
         elsif S.Buffer_Lifecycle.File_Info.External_Change_Surfaced then
            return Localization.Text ("ui.changed_on_disk");
         elsif S.Buffer_Lifecycle.File_Info.Unreadable_Target_Surfaced
           or else S.Buffer_Lifecycle.File_Info.Last_Reload_Failed
           or else S.Buffer_Lifecycle.File_Info.Last_Revert_Failed
         then
            return Localization.Text ("ui.unreadable");
         elsif S.Buffer_Lifecycle.File_Info.Unwritable_Target_Surfaced then
            return Localization.Text ("ui.read_only");
         elsif S.Buffer_Lifecycle.File_Info.Last_Save_Failed then
            return Localization.Text ("ui.save_conflict");
         elsif S.Buffer_Lifecycle.File_Info.Dirty then
            return Localization.Text ("ui.modified");
         else
            return Localization.Text ("ui.clean");
         end if;
      end File_State_Label;

      function Pending_Status_Label return String
      is
      begin
         if Editor.Pending_Transitions.Has_Pending (S.Workflow.Pending_Transitions) then
            return Localization.Text
                     ("ui.tpl.confirmation_required", "question",
                      Editor.Pending_Transitions.Display_Text (S.Workflow.Pending_Transitions));
         elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_Active then
            if S.Buffer_Lifecycle.Dirty_Close_Prompt_Save_Failure_Count > 0 then
               return Localization.Text ("ui.dirty_close_review_save_failed_buffer_remains_open");
            elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_Conflicted_Count > 0 then
               return Localization.Text ("ui.dirty_close_review_file_conflict_requires_resolution");
            elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_Unwritable_Count > 0 then
               return Localization.Text ("ui.dirty_close_review_file_is_unwritable");
            elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_Missing_Count > 0 then
               return Localization.Text ("ui.dirty_close_review_backing_file_is_missing");
            elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_Untitled_Count > 0 then
               return Localization.Text ("ui.dirty_close_review_scratch_buffer_requires_discard_or_ca");
            elsif S.Buffer_Lifecycle.Dirty_Close_Prompt_All_Buffers then
               return Localization.Text ("ui.dirty_close_review_save_all_discard_all_or_cancel");
            else
               return Localization.Text ("ui.dirty_close_review_save_discard_or_cancel");
            end if;
         elsif S.Buffer_Lifecycle.File_Conflict_Prompt_Active then
            if S.Buffer_Lifecycle.File_Conflict_Prompt_Dirty then
               return Localization.Text ("ui.file_conflict_keep_buffer_reload_from_disk_overwrite_dis");
            else
               return Localization.Text ("ui.file_conflict_keep_buffer_reload_from_disk_or_cancel");
            end if;
         elsif S.Buffer_Lifecycle.File_Target_Prompt_Active then
            return Localization.Text ("ui.pending_file_target");
         else
            return "";
         end if;
      end Pending_Status_Label;

      function Project_State_Label return String
      is
         Pending_Kind : constant Editor.Pending_Transitions.Pending_Transition_Kind :=
           Editor.Pending_Transitions.Target_Kind (S.Workflow.Pending_Transitions);
      begin
         case Pending_Kind is
            when Editor.Pending_Transitions.Pending_Open_Project
               | Editor.Pending_Transitions.Pending_Switch_Project
               | Editor.Pending_Transitions.Pending_Open_Recent_Project
               | Editor.Pending_Transitions.Pending_Restore_Workspace =>
               return Localization.Text ("ui.project_switch_pending");
            when Editor.Pending_Transitions.Pending_Close_Project
               | Editor.Pending_Transitions.Pending_Clear_Project =>
               return Localization.Text ("ui.project_close_pending");
            when others =>
               null;
         end case;

         if Snap.Has_Project then
            return Localization.Text ("ui.tpl.project_name", "project", To_String (Snap.Project_Label));
         else
            return Localization.Text ("ui.no_project_open_sentence");
         end if;
      end Project_State_Label;

      function Undo_Redo_Label return String
      is
         Undo : constant Boolean := not Editor.History.Undo_Stack.Is_Empty;
         Redo : constant Boolean := not Editor.History.Redo_Stack.Is_Empty;
      begin
         if Undo and Redo then
            return Localization.Text ("ui.undo_redo_available");
         elsif Undo then
            return Localization.Text ("ui.undo_available");
         elsif Redo then
            return Localization.Text ("ui.redo_available");
         else
            return Localization.Text ("ui.undo_redo_unavailable");
         end if;
      end Undo_Redo_Label;

      function Outline_Status_Label return String
      is
         Summary : constant Editor.Outline.Outline_Summary :=
           Editor.Outline.Summary (S.Outline_Runtime.Outline);
         Filter  : constant String := Editor.Outline.Filter_Text (S.Outline_Runtime.Outline);
      begin
         if Editor.Outline.Last_Extraction_Source_Class (S.Outline_Runtime.Outline) =
           Editor.Outline.Stale_Extracted_Outline
         then
            return Localization.Text ("ui.outline_stale");
         end if;

         case Summary.Source_Class is
            when Editor.Outline.No_Outline =>
               return Localization.Text ("ui.outline_not_refreshed_3");
            when Editor.Outline.Stale_Extracted_Outline =>
               return Localization.Text ("ui.outline_stale");
            when Editor.Outline.Unsupported_Content | Editor.Outline.Extraction_Failed =>
               return Localization.Text ("ui.outline_unavailable");
            when others =>
               if Filter /= "" then
                  return Localization.Text
                           ("ui.tpl.outline_filter_of",
                            Arguments =>
                              [Localization.Argument_Of
                                 ("filtered_navigable_symbol_coun",
                                  Localization.Number (Editor.Outline.Filtered_Navigable_Symbol_Count
                                                         (S.Outline_Runtime.Outline))),
                               Localization.Argument_Of
                                 ("navigable_symbol_count",
                                  Localization.Number (Editor.Outline.Navigable_Symbol_Count
                                                         (S.Outline_Runtime.Outline)))]);
               elsif Editor.Outline.Has_Current_Symbol (S.Outline_Runtime.Outline) then
                  return Localization.Text
                           ("ui.tpl.outline_current", "symbol",
                            Editor.Outline.Current_Symbol_Label (S.Outline_Runtime.Outline));
               else
                  return Localization.Text
                           ("ui.tpl.outline_symbols", "count",
                            Localization.Number (Editor.Outline.Navigable_Symbol_Count (S.Outline_Runtime.Outline)));
               end if;
         end case;
      end Outline_Status_Label;

      function Diagnostics_Status_Label return String
      is
         Errors   : Natural := 0;
         Warnings : Natural := 0;
      begin
         for D of S.Panel.Diagnostics loop
            case D.Severity is
               when Editor.Diagnostics.Error =>
                  Errors := Errors + 1;
               when Editor.Diagnostics.Warning =>
                  Warnings := Warnings + 1;
               when others =>
                  null;
            end case;
         end loop;

         if Snap.Total_Diagnostic_Count = 0 then
            return Localization.Text ("ui.no_diagnostics_sentence");
         elsif Errors > 0 or else Warnings > 0 then
            return Localization.Text
                     ("ui.render_packet.diagnostics_counts",
                      Arguments =>
                        [Localization.Argument_Of
                           ("errors",
                            Localization.Counted
                              ("ui.feature_messages.error_one", "ui.feature_messages.error_many", Errors)),
                         Localization.Argument_Of
                           ("warnings",
                            Localization.Counted
                              ("ui.feature_messages.warning_one", "ui.feature_messages.warning_many", Warnings))]);
         else
            return Localization.Text
                     ("ui.tpl.diagnostics_total", "count",
                      Localization.Number (Snap.Total_Diagnostic_Count));
         end if;
      end Diagnostics_Status_Label;

      function Build_Status_Label return String
      is
         Label : constant String :=
           Editor.Build_Result_Summary.Status_Label (S.Build.Latest_Result);
         Build_UI_View : constant Editor.Build_UI.Build_UI_Render_Snapshot :=
           Editor.Build_UI.Build_Render_Snapshot
             (S.Build.Build_UI,
              S.Build.Latest_Result,
              S.Build.Latest_Output_Details);
         Validation : constant Editor.Build_UI.Public_Build_UI_Validation_Status :=
           Editor.Build_UI.Validate_Build_UI_State (S.Build.Build_UI);
         Candidate_Stale : constant Boolean :=
           S.Build.Build_UI.Selected_Candidate_Stale
           or else Validation = Editor.Build_UI.Build_UI_Rejected_Selected_Candidate_Stale;

         --  The result's status without the "Build" its label starts with: the
         --  status word, chosen by the result's kind rather than cut from the
         --  label, whose wording depends on the language.
         function Normalized_Result_Label return String
         is
         begin
            case S.Build.Latest_Result.Kind is
               when Editor.Build_Result_Summary.Build_Result_Summary_None =>
                  return Label;
               when Editor.Build_Result_Summary.Build_Result_Summary_Succeeded =>
                  return Localization.Text ("ui.succeeded");
               when Editor.Build_Result_Summary.Build_Result_Summary_Failed =>
                  return Localization.Text ("ui.failed");
               when Editor.Build_Result_Summary.Build_Result_Summary_Unavailable =>
                  return Localization.Text ("ui.render_packet.build_unavailable_check_run_availability");
               when Editor.Build_Result_Summary.Build_Result_Summary_Timed_Out =>
                  return Localization.Text ("ui.timed_out");
               when Editor.Build_Result_Summary.Build_Result_Summary_Cancelled =>
                  return Localization.Text ("ui.cancelled");
               when Editor.Build_Result_Summary.Build_Result_Summary_Output_Truncated =>
                  return Localization.Text ("ui.build_output_details.output_truncated");
            end case;
         end Normalized_Result_Label;

         function Duration_Suffix return String
         is
         begin
            if not S.Build.Latest_Result.Has_Duration then
               return "";
            else
               return ", "
                 & Editor.Build_Result_Summary.Duration_Label (S.Build.Latest_Result);
            end if;
         end Duration_Suffix;

         function Command_Suffix return String
         is
            Label : constant String :=
              Editor.Build_Result_Summary.Command_Label (S.Build.Latest_Result);
         begin
            if Localization.English_Of (Label) = "command unavailable" then
               return "";
            else
               return ", " & Label;
            end if;
         end Command_Suffix;

         function Diagnostics_Suffix return String
         is
         begin
            if S.Build.Latest_Result.Has_Diagnostics_Count then
               return Localization.Text
                        ("ui.tpl.diagnostics_3", "diagnostics_count_if_available",
                         Localization.Number (S.Build.Latest_Result.Diagnostics_Count_If_Available));
            else
               return "";
            end if;
         end Diagnostics_Suffix;

         function Detail_Suffix return String is
         begin
            return Command_Suffix & Duration_Suffix & Diagnostics_Suffix;
         end Detail_Suffix;

         function Action_Rows_Suffix return String
         is
            Result : Unbounded_String := Null_Unbounded_String;
         begin
            if Build_UI_View.Actions.Is_Empty then
               return "";
            end if;

            for I in Build_UI_View.Actions.First_Index ..
              Build_UI_View.Actions.Last_Index
            loop
               declare
                  Row : constant Editor.Build_UI.Build_UI_Action_Row :=
                    Build_UI_View.Actions.Element (I);
                  Reason : constant String := To_String (Row.Disabled_Reason);
               begin
                  Append (Result, ASCII.LF);
                  if Row.Selected then
                     Append (Result, "  > ");
                  else
                     Append (Result, "  - ");
                  end if;
                  Append (Result, To_String (Row.Label));
                  Append (Result, " [");
                  Append (Result, To_String (Row.Command_Name));
                  Append (Result, "]");
                  if Row.Enabled then
                     Append (Result, " " & Localization.Text ("ui.render_packet.action_enabled"));
                  elsif Reason'Length > 0 then
                     Append
                       (Result,
                        " " & Localization.Text ("ui.render_packet.action_disabled_reason", "reason", Reason));
                  else
                     Append (Result, " " & Localization.Text ("ui.render_packet.action_disabled"));
                  end if;
               end;
            end loop;
            return To_String (Result);
         end Action_Rows_Suffix;

      begin
         if Build_UI_View.Visible then
            return Localization.Text
                     ("ui.render_packet.build_panel_status",
                      Arguments =>
                        [Localization.Argument_Of ("candidates", To_String (Build_UI_View.Candidate_Count_Label)),
                         Localization.Argument_Of
                           ("refresh", To_String (Build_UI_View.Candidate_Refresh_Action_Label)),
                         Localization.Argument_Of ("request", To_String (Build_UI_View.Request_Status_Label)),
                         Localization.Argument_Of ("run", To_String (Build_UI_View.Run_Command_Status_Label)),
                         Localization.Argument_Of ("hint", To_String (Build_UI_View.Run_Recovery_Hint))])
              & ASCII.LF
              & Localization.Text ("ui.render_packet.actions_heading")
              & Action_Rows_Suffix;
         end if;

         if S.Build.Latest_Result.Has_Result then
            if S.Build.Latest_Result.Stdout_Truncated
              or else S.Build.Latest_Result.Stderr_Truncated
            then
               if Candidate_Stale then
                  return Localization.Text
                           ("ui.tpl.build_output_truncated_candidate_stale",
                            Arguments =>
                              [Localization.Argument_Of ("normalized_result_label", Normalized_Result_Label),
                               Localization.Argument_Of ("detail_suffix", Detail_Suffix)]);
               else
                  return Localization.Text
                           ("ui.tpl.build_output_truncated",
                            Arguments =>
                              [Localization.Argument_Of ("normalized_result_label", Normalized_Result_Label),
                               Localization.Argument_Of ("detail_suffix", Detail_Suffix)]);
               end if;
            elsif Candidate_Stale then
               return Localization.Text
                        ("ui.tpl.build_candidate_stale",
                         Arguments =>
                           [Localization.Argument_Of ("normalized_result_label", Normalized_Result_Label),
                            Localization.Argument_Of ("detail_suffix", Detail_Suffix)]);
            else
               return Localization.Text
                        ("ui.tpl.build",
                         Arguments =>
                           [Localization.Argument_Of ("normalized_result_label", Normalized_Result_Label),
                            Localization.Argument_Of ("detail_suffix", Detail_Suffix)]);
            end if;
         elsif Candidate_Stale then
            return Localization.Text ("ui.build_candidate_stale");
         elsif Validation = Editor.Build_UI.Build_UI_Rejected_Missing_Consent
           or else Validation = Editor.Build_UI.Build_UI_Rejected_Stale_Consent
         then
            return Localization.Text ("ui.build_consent_required_3");
         elsif Validation = Editor.Build_UI.Build_UI_Valid then
            return Localization.Text ("ui.build_ready_2");
         else
            return Localization.Text ("ui.tpl.build_status", "status", Editor.Build_UI.Recovery_Message (Validation));
         end if;
      end Build_Status_Label;

      function Search_Status_Label return String
      is
         Count : constant Natural :=
           Editor.Project_Search.Result_Count (S.Surface.Project_Search);
         Replace_Count : constant Natural :=
           Editor.Project_Search.Included_Replacement_Count (S.Surface.Project_Search);
      begin
         if Editor.Project_Search.Replace_Preview_Is_Stale (S.Surface.Project_Search) then
            return Localization.Text ("ui.replace_stale_preview");
         elsif Editor.Project_Search.Replace_Preview_Status (S.Surface.Project_Search) =
           Editor.Project_Search.Project_Replace_Preview_Ok
         then
            return Localization.Text
                     ("ui.tpl.replace_preview", "count",
                      Localization.Number (Replace_Count));
         elsif Editor.Project_Search.Is_Stale (S.Surface.Project_Search) then
            return Localization.Text ("ui.search_stale");
         elsif not Editor.Project_Search.Has_Query (S.Surface.Project_Search) then
            return Localization.Text ("ui.search_no_query");
         elsif Editor.Project_Search.Results_Truncated (S.Surface.Project_Search)
           or else Editor.Project_Search.Was_Truncated (S.Surface.Project_Search)
         then
            return Localization.Text
                     ("ui.tpl.search_results_limit_reached", "count",
                      Localization.Number (Count));
         elsif Count = 0 then
            return Localization.Text ("ui.search_no_matches_2");
         else
            return Localization.Text
                     ("ui.tpl.search_results", "count",
                      Localization.Number (Count));
         end if;
      end Search_Status_Label;

      function Quick_Open_Status_Label return String
      is
         Count : constant Natural := Editor.Quick_Open.Visible_Count (S.Surface.Quick_Open);
         Scope : constant String := Editor.Quick_Open.Path_Scope (S.Surface.Quick_Open);
         Filter : constant Editor.Quick_Open.Quick_Open_File_Kind_Filter :=
           Editor.Quick_Open.File_Kind_Filter (S.Surface.Quick_Open);
      begin
         if not Editor.Quick_Open.Is_Open (S.Surface.Quick_Open) then
            if Scope'Length = 0 and then Filter = Editor.Quick_Open.All_Files then
               return "";
            elsif Scope'Length > 0 then
               return Localization.Text
                        ("ui.tpl.quick_open_scope_3",
                         Arguments =>
                           [Localization.Argument_Of ("scope", Scope),
                            Localization.Argument_Of
                              ("file_kind_filter_name",
                               Editor.Quick_Open.File_Kind_Filter_Name (Filter))]);
            else
               return Localization.Text
                        ("ui.tpl.quick_open_status", "status",
                         Editor.Quick_Open.File_Kind_Filter_Name (Filter));
            end if;
         elsif Editor.Quick_Open.Query_Text (S.Surface.Quick_Open) = "" then
            return Localization.Text ("ui.quick_open_type_to_open_file");
         elsif Count = 0 then
            return Localization.Text ("ui.quick_open_no_matches_2");
         else
            return Localization.Text
                     ("ui.tpl.quick_open_matches", "count",
                      Localization.Number (Count));
         end if;
      end Quick_Open_Status_Label;

      function File_Tree_Status_Label return String
      is
         Scan : constant Editor.File_Tree.File_Tree_Scan_Result :=
           Editor.File_Tree.Scan_Status (S.Surface.File_Tree);
         Files : constant Natural := Editor.File_Tree.File_Node_Count (S.Surface.File_Tree);
      begin
         case Scan.Status is
            when Editor.File_Tree.File_Tree_No_Project =>
               return Localization.Text ("ui.file_tree_no_project_open_sentence");
            when Editor.File_Tree.File_Tree_Scan_Ok =>
               if Files = 0 then
                  return Localization.Text ("ui.file_tree_ready_2");
               else
                  return Localization.Text
                           ("ui.tpl.file_tree_files", "count",
                            Localization.Number (Files));
               end if;
            when Editor.File_Tree.File_Tree_Root_Not_Found
               | Editor.File_Tree.File_Tree_Invalid_Root =>
               return Localization.Text ("ui.file_tree_refresh_required_2");
            when others =>
               return Localization.Text ("ui.file_tree_unavailable_2");
         end case;
      end File_Tree_Status_Label;

      function Workspace_Status_Label return String
      is
      begin
         if S.Project_Runtime.Post_Restore_Feedback_Current
           and then S.Project_Runtime.Last_Restore_Summary_Available
         then
            return Localization.Text
                     ("ui.tpl.workspace_label", "status",
                      Editor.Workspace_Persistence.Restore_Details_Label (S.Project_Runtime.Last_Restore_Summary));
         elsif S.Project_Runtime.Post_Restore_Feedback_Current then
            return Localization.Text ("ui.workspace_restore_feedback");
         else
            return "";
         end if;
      end Workspace_Status_Label;

      function Recent_Projects_Status_Label return String
      is
         Count : constant Natural := Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects);
         Missing : constant Natural :=
           Editor.Recent_Projects.Unavailable_Count (S.Project_Runtime.Recent_Projects);
      begin
         if Count = 0 then
            return "";
         elsif Missing > 0 then
            return Localization.Text
                     ("ui.tpl.recent_projects_entries_missing",
                      Arguments =>
                        [Localization.Argument_Of ("count", Localization.Number (Count)),
                         Localization.Argument_Of ("missing", Localization.Number (Missing))]);
         else
            return Localization.Text
                     ("ui.tpl.recent_entries", "count",
                      Localization.Number (Count));
         end if;
      end Recent_Projects_Status_Label;

      function Startup_Status_Label return String
      is
      begin
         if Editor.Startup_Readiness.Has_Recorded_Startup_Summary then
            return Editor.Startup_Readiness.Status_Bar_Label
              (Editor.Startup_Readiness.Current_Startup_Summary);
         else
            return "";
         end if;
      end Startup_Status_Label;

      function Build_Status_Snapshot
        return Editor.Status_Bar.Status_Bar_Snapshot
      is
         Result : Editor.Status_Bar.Status_Bar_Snapshot;
         Found  : Boolean := False;
         Msg    : Editor.Messages.Editor_Message;
         Msg_Text : Unbounded_String := Null_Unbounded_String;
      begin
         Result.File_Name := Snap.File_Name;
         if Length (Result.File_Name) = 0 then
            Result.File_Name := To_Unbounded_String (Localization.Text ("ui.untitled"));
         end if;
         Result.File_Label := To_Unbounded_String (File_Label);
         Result.Buffer_Kind_Label := To_Unbounded_String (Buffer_Kind_Label);
         Result.File_State_Label := To_Unbounded_String (File_State_Label);
         Result.Has_Active_Buffer := Editor.State.Has_Active_Buffer (S);
         Result.Is_Dirty := Snap.Is_Dirty;
         if Snap.Is_Dirty then
            Result.Dirty_State_Label := To_Unbounded_String (Localization.Text ("ui.modified"));
         end if;
         Result.Cursor_Row := Snap.Primary_Caret_Logical_Row;
         Result.Cursor_Column := Snap.Primary_Caret_Col;
         Result.Selection_Count := Snap.Selection_Count;
         Result.Selected_Character_Count := Snap.Selected_Character_Count;
         Result.Selected_Line_Count := Snap.Selected_Line_Count;
         Result.Rectangular_Selection_Active := Snap.Rectangular_Selection_Count > 0;
         Result.Undo_Redo_Label := To_Unbounded_String (Undo_Redo_Label);
         Result.Caret_Count := Natural'Max (1, Snap.Caret_Count);
         Result.Line_Number_Mode := To_Unbounded_String (Line_Mode_Text);
         Result.Find_Active_Match :=
           (if Snap.Active_Find_Match.Index = Editor.Search.No_Search_Match
            then 0
            else Natural (Snap.Active_Find_Match.Index));
         Result.Active_Find_Match_Count := Snap.Total_Find_Match_Count;
         --  Status/render packet projection fields are derived
         --  from canonical active-buffer Find snapshot data only.
         Result.Find_Input_Open := Snap.Find_Visible;
         Result.Find_Query_Present := Length (Snap.Find_Query) > 0;
         Result.Find_Wrapped := Snap.Find_Wrapped;
         Result.Diagnostic_Count := Snap.Total_Diagnostic_Count;
         Result.Has_Project := Snap.Has_Project;
         Result.Project_Label := Snap.Project_Label;
         Result.Project_State_Label := To_Unbounded_String (Project_State_Label);
         Result.Focus_Label := To_Unbounded_String (Focus_Label);
         Result.Active_Panel_Label := To_Unbounded_String (Active_Panel_Label);
         Result.Input_Mode_Label := To_Unbounded_String (Input_Mode_Label);
         Result.Overlay_Query_Active :=
           Editor.Focus_Management.Overlay_Query_Active (S);
         Result.Focus_Hint :=
           To_Unbounded_String
             (Editor.Contextual_Help.Focus_Hint
                (Focus_Label, Editor.Command_Palette.Current_Config.Show_Keybindings));
         Result.Lifecycle_Hint :=
           To_Unbounded_String (Editor.Lifecycle_Guidance.Status_Bar_Hint (S));
         Result.Pending_Confirmation_Label := To_Unbounded_String (Pending_Status_Label);
         Result.Outline_Status_Label := To_Unbounded_String (Outline_Status_Label);
         Result.Diagnostics_Status_Label := To_Unbounded_String (Diagnostics_Status_Label);
         Result.Build_Status_Label := To_Unbounded_String (Build_Status_Label);
         Result.Search_Status_Label := To_Unbounded_String (Search_Status_Label);
         Result.Quick_Open_Status_Label :=
           To_Unbounded_String (Quick_Open_Status_Label);
         Result.File_Tree_Status_Label :=
           To_Unbounded_String (File_Tree_Status_Label);
         Result.Workspace_Status_Label :=
           To_Unbounded_String (Workspace_Status_Label);
         Result.Recent_Projects_Status_Label :=
           To_Unbounded_String (Recent_Projects_Status_Label);
         Result.Outline_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Outline_Status_Label);
         Result.Diagnostics_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Diagnostics_Status_Label);
         Result.Build_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Build_Status_Label);
         Result.Search_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Search_Status_Label);
         Result.Quick_Open_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Quick_Open_Status_Label);
         Result.File_Tree_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.File_Tree_Status_Label);
         Result.Workspace_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For (Result.Workspace_Status_Label);
         Result.Recent_Projects_Status_Kind :=
           Editor.Status_Bar.Status_Message_Kind_For
             (Result.Recent_Projects_Status_Label);
         Result.Startup_Status_Label :=
           To_Unbounded_String (Startup_Status_Label);
         if Editor.Buffers.Global_Has_Active_Buffer_Group then
            if Length (Result.Lifecycle_Hint) > 0 then
               Append (Result.Lifecycle_Hint, " | ");
            end if;
            Append
              (Result.Lifecycle_Hint,
               Localization.Text
                 ("ui.tpl.group_4", "global_active_buffer_group",
                  Editor.Buffers.Global_Active_Buffer_Group));
         end if;
         if Snap.Feature_Panel_Visible
           and then Editor.Feature_Panel.Is_Known_Feature (Snap.Active_Feature)
         then
            Result.Active_Feature_Label :=
              To_Unbounded_String
                (Editor.Feature_Panel.Feature_Display_Label (Snap.Active_Feature));
         end if;
         Msg := Editor.Messages.Active_Message (Snap.Messages, Found);
         if Found then
            Msg_Text := To_Unbounded_String (Editor.Messages.Text (Msg));
            if Snap.Post_Restore_Feedback_Current
              or else not Is_Restore_Feedback (To_String (Msg_Text))
            then
               Result.Has_Command_Feedback := True;
               Result.Command_Feedback := Msg_Text;
               Result.Command_Feedback_Severity :=
                 To_Unbounded_String (Severity_Label (Editor.Messages.Severity (Msg)));
            end if;
         end if;
         return Result;
      end Build_Status_Snapshot;
   begin
      if Snap.Terminal_Tasks.Visible then
         Editor.Terminal_Tasks.Surface_Rendering.Build_Packet
           (Packet         => Out_Packet,
            State          => S,
            Layout_Config  => Layout,
            Viewport_Width => Editor.View.Viewport_Width,
            Viewport_Height => Editor.View.Viewport_Height,
            Cell_W         => Cell_W,
            Cell_H         => Cell_H);
      elsif Editor.Panels.Active_Bottom_Content (Layout.Panels) = Editor.Panels.Search_Results_Content then
         Editor.Search_Results.Surface_Rendering.Build_Packet
           (Packet         => Out_Packet,
            State          => S,
            Layout_Config  => Layout,
            Viewport_Width => Editor.View.Viewport_Width,
            Viewport_Height => Editor.View.Viewport_Height,
            Cell_W         => Cell_W,
            Cell_H         => Cell_H);
      else
         Editor.Problems.Surface_Rendering.Build_Packet
           (Packet         => Out_Packet,
            State          => S,
            Layout_Config  => Layout,
            Viewport_Width => Editor.View.Viewport_Width,
            Viewport_Height => Editor.View.Viewport_Height,
            Cell_W         => Cell_W,
            Cell_H         => Cell_H);
      end if;

      declare
         Status_Snapshot : constant Editor.Status_Bar.Status_Bar_Snapshot :=
           Build_Status_Snapshot;
      begin
         Editor.Status_Bar.Surface_Rendering.Build_Packet
           (Packet         => Out_Packet,
            Snapshot       => Status_Snapshot,
            Layout_Config  => Layout,
            Viewport_Width => Editor.View.Viewport_Width,
            Viewport_Height => Editor.View.Viewport_Height,
            Cell_W         => Cell_W,
            Cell_H         => Cell_H);
      end;

      declare
         Pending_Visible : Boolean := False;
         Pending_Background : Guikit.Draw.Rectangle_Command_Vectors.Vector;
         Pending_Summary_Text : Guikit.Draw.Text_Command_Vectors.Vector;
         Pending_Action_Text : Guikit.Draw.Text_Command_Vectors.Vector;
         Pending_Accessibility : Guikit.Draw.Accessibility_Node_Vectors.Vector;
      begin
         Editor.Pending_Transition_Bar.Surface_Rendering.Build_Packet
           (Packet         => Out_Packet,
            State          => S,
            Pending        => S.Workflow.Pending_Transitions,
            Layout_Config  => Layout,
            Viewport_Width => Editor.View.Viewport_Width,
            Viewport_Height => Editor.View.Viewport_Height,
            Cell_W         => Cell_W,
            Cell_H         => Cell_H);
      end;
   end Render;

end Editor.Render_Packet.Panel_Surfaces;
