with Editor.Interface_Text;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Workflow_Messages;
with Editor.Localization;

package body Editor.Status_Bar.Text_Format is

   function Enabled
     (Config : Status_Bar_Config) return Boolean
   is
   begin
      return Config.Enabled;
   end Enabled;

   function Height_In_Rows
     (Config : Status_Bar_Config) return Natural
   is
   begin
      if Enabled (Config) then
         return 1;
      else
         return 0;
      end if;
   end Height_In_Rows;

   function Plural
     (Count       : Natural;
      Singular    : String;
      Plural_Text : String) return String
   is
   begin
      if Count = 1 then
         return Singular;
      else
         return Plural_Text;
      end if;
   end Plural;

   function Status_Truncate_Label
     (Text        : String;
      Max_Columns : Natural := 64) return String
   is
      Clean : String := Text;
   begin
      for I in Clean'Range loop
         if Clean (I) = ASCII.CR
           or else Clean (I) = ASCII.LF
           or else Clean (I) = ASCII.HT
         then
            Clean (I) := ' ';
         end if;
      end loop;

      if Max_Columns = 0 then
         return "";
      elsif Editor.Interface_Text.Columns (Clean) <= Max_Columns then
         return Clean;
      elsif Max_Columns = 1 then
         return ".";
      elsif Max_Columns = 2 then
         return "..";
      elsif Max_Columns = 3 then
         return "...";
      else
         return Editor.Interface_Text.Head (Clean, Max_Columns - 3) & "...";
      end if;
   end Status_Truncate_Label;

   function Segment_Text
     (Value : Unbounded_String) return String
   is
   begin
      return Status_Truncate_Label
        (Editor.Commands.Workflow_Messages.Normalize_Workflow_Message
           (To_String (Value)));
   end Segment_Text;

   function Status_Segment_Text
     (Value : Unbounded_String) return String
   is
      Raw_Text : constant String := Ada.Strings.Fixed.Trim
        (To_String (Value), Ada.Strings.Both);
      Text : constant String := Segment_Text (Value);
      --  What the message says in English: the variants below are recognized
      --  by their English, whatever language Text is shown in.
      Raw_English : constant String := Localization.English_Of (Raw_Text);
      English     : constant String := Localization.English_Of (Text);

      function Diagnostics_Target_Status return String is
      begin
         if English = "Diagnostics: target file missing"
           or else English = "Diagnostics: Target file missing"
           or else English = "Diagnostics: Target file missing."
           or else English = "Diagnostics: target file missing or unavailable"
           or else English = "Diagnostics: Target file missing or unavailable"
           or else English = "Diagnostics: Target file missing or unavailable."
           or else English = "Diagnostics: diagnostic target file is unavailable"
           or else English = "Diagnostics: Diagnostic target file is unavailable"
           or else English = "Diagnostics: Diagnostic target file is unavailable."
           or else English = "Diagnostics: target no longer exists"
           or else English = "Diagnostics: Target no longer exists"
           or else English = "Diagnostics: Target no longer exists."
         then
            return Localization.Text ("ui.diagnostics_target_no_longer_exists_sentence");
         elsif English = "Diagnostics: no source target"
           or else English = "Diagnostics: No source target"
           or else English = "Diagnostics: No source target."
           or else English = "Diagnostics: selected diagnostic has no source target"
           or else English = "Diagnostics: Selected diagnostic has no source target"
           or else English = "Diagnostics: Selected diagnostic has no source target."
         then
            return Localization.Text ("ui.diagnostics_selected_diagnostic_has_no_source_target_sentence");
         elsif English = "Diagnostics: diagnostic target line is unavailable"
           or else English = "Diagnostics: Diagnostic target line is unavailable"
           or else English = "Diagnostics: Diagnostic target line is unavailable."
           or else English = "Diagnostics: target line unavailable"
           or else English = "Diagnostics: Target line unavailable"
           or else English = "Diagnostics: Target line unavailable."
           or else English = "Diagnostics: target line is unavailable"
           or else English = "Diagnostics: Target line unavailable"
           or else English = "Diagnostics: Target line unavailable."
         then
            return Localization.Text ("ui.diagnostics_target_line_is_unavailable");
         else
            return "";
         end if;
      end Diagnostics_Target_Status;
   begin
      declare
         Diagnostics_Status : constant String := Diagnostics_Target_Status;
      begin
         if Diagnostics_Status'Length > 0 then
            return Diagnostics_Status;
         end if;
      end;

      if English = "Search: stale"
        or else English = "Search: replacement target changed; rerun search"
        or else English = "Search: Replacement target changed; rerun search"
        or else English = "Search: Replacement target changed; rerun search."
        or else English = "Search: search result is stale; rerun search"
        or else English = "Search: Search result is stale; rerun search"
        or else English = "Search: Search result is stale; rerun search."
      then
         return Localization.Text ("ui.search_target_is_stale_refresh_required");
      elsif Raw_English = "Search Results: no active buffer"
        or else Raw_English = "Search Results: no active buffer."
        or else English = "Search: no active buffer"
        or else English = "Search: No active buffer"
        or else English = "Search: No active buffer."
      then
         return Localization.Text ("ui.search_no_active_buffer_sentence");
      elsif Raw_English = "Search Results: no selected result"
        or else Raw_English = "Search Results: no selected result."
        or else English = "Search: no file selected"
        or else English = "Search: No file selected"
        or else English = "Search: No file selected."
      then
         return Localization.Text ("ui.search_no_file_selected_sentence");
      elsif English = "Search: search result target unavailable"
        or else English = "Search: Search result target unavailable"
        or else English = "Search: Search result target unavailable."
        or else English = "Search: target no longer exists"
        or else English = "Search: Target no longer exists"
        or else English = "Search: Target no longer exists."
      then
         return Localization.Text ("ui.search_target_no_longer_exists_2_sentence");
      elsif Raw_English = "Project Search unavailable: no project open"
        or else Raw_English = "Project Search unavailable: no project open."
        or else English = "Project Search: no project"
        or else English = "Project Search: No project"
        or else English = "Project Search: no project open"
        or else English = "Project Search: No project open"
        or else English = "Project Search: No project open."
        or else English = "Search: no project"
        or else English = "Search: No project"
        or else English = "Search: no project open"
        or else English = "Search: No project open"
        or else English = "Search: No project open."
      then
         return Localization.Text ("ui.search_no_project_open_sentence");
      elsif English = "Search: no query"
        or else English = "Search: No search query"
        or else English = "Search: No search query."
        or else Raw_English = "Search Results: no query"
        or else Raw_English = "Search Results: no query."
      then
         return Localization.Text ("ui.search_no_search_query_sentence");
      elsif English = "Search: no matches"
        or else English = "Search: No matches"
        or else English = "Search: No matches."
        or else English = "Search: no results"
        or else English = "Search: No search results"
        or else English = "Search: No search results."
        or else Raw_English = "Search Results: no matches"
        or else Raw_English = "Search Results: no matches."
        or else Raw_English = "Project search completed: no matches"
        or else Raw_English = "Project search completed: no matches."
      then
         return Localization.Text ("ui.search_no_search_results_sentence");
      elsif English = "Replace: stale preview"
        or else English = "Replace: replacement target changed; rerun search"
        or else English = "Replace: Replacement target changed; rerun search"
        or else English = "Replace: Replacement target changed; rerun search."
      then
         return Localization.Text ("ui.replace_target_is_stale_refresh_required");
      elsif English = "Replace: no replacement preview"
        or else English = "Replace: No replacement preview"
        or else English = "Replace: No replacement preview."
        or else Raw_English = "No replacement preview"
        or else Raw_English = "No replacement preview."
      then
         return Localization.Text ("ui.replace_no_replacement_preview_sentence");
      elsif English = "Replace: replacement target is unavailable"
        or else English = "Replace: Replacement target is unavailable"
        or else English = "Replace: Replacement target is unavailable."
        or else English = "Replace: replacement target no longer exists"
        or else English = "Replace: Replacement target no longer exists"
        or else English = "Replace: Replacement target no longer exists."
      then
         return Localization.Text ("ui.replace_target_no_longer_exists");
      elsif English = "Replace: replacement target is outside project"
        or else English = "Replace: Replacement target is outside project"
        or else English = "Replace: Replacement target is outside project."
      then
         return Localization.Text ("ui.replace_target_is_outside_the_current_project");
      elsif English = "Replace: replacement target is read-only"
        or else English = "Replace: Replacement target is read-only"
        or else English = "Replace: Replacement target is read-only."
      then
         return Localization.Text ("ui.replace_file_is_not_writable");
      elsif English = "Replace: replacement target is not a regular file"
        or else English = "Replace: Replacement target is not a regular file"
        or else English = "Replace: Replacement target is not a regular file."
      then
         return Localization.Text ("ui.replace_target_is_not_a_file");
      elsif English = "Replace: replacement target path is invalid"
        or else English = "Replace: Replacement target path is invalid"
        or else English = "Replace: Replacement target path is invalid."
      then
         return Localization.Text ("ui.replace_invalid_file_path");
      elsif English = "Replace: replacement text must be single-line"
        or else English = "Replace: Replacement text must be single-line"
        or else English = "Replace: Replacement text must be single-line."
      then
         return Localization.Text ("ui.replace_replacement_text_must_be_single_line_sentence");
      elsif English = "Replace: could not open file for replacement"
        or else English = "Replace: Could not open file for replacement"
        or else English = "Replace: Could not open file for replacement."
      then
         return Localization.Text ("ui.replace_could_not_open_file");
      elsif English = "Quick Open: no matches"
        or else English = "Quick Open: No matches"
        or else English = "Quick Open: No matches."
      then
         return Localization.Text ("ui.quick_open_no_matches_sentence");
      elsif Raw_English = "Quick Open unavailable: no project open"
        or else Raw_English = "Quick Open unavailable: no project open."
        or else English = "Quick Open: no project"
        or else English = "Quick Open: No project"
        or else English = "Quick Open: no project open"
        or else English = "Quick Open: No project open"
        or else English = "Quick Open: No project open."
      then
         return Localization.Text ("ui.quick_open_no_project_open_sentence");
      elsif English = "Quick Open: no result selected"
        or else English = "Quick Open: No result selected"
        or else English = "Quick Open: No result selected."
        or else English = "Quick Open: no file selected"
        or else English = "Quick Open: No file selected"
        or else English = "Quick Open: No file selected."
      then
         return Localization.Text ("ui.quick_open_no_file_selected_sentence");
      elsif English = "Outline: stale" then
         return Localization.Text ("ui.outline_target_is_stale_refresh_required");
      elsif Raw_English = "Outline unavailable: no active buffer"
        or else Raw_English = "Outline unavailable: no active buffer."
        or else English = "Outline: no active buffer"
        or else English = "Outline: No active buffer"
        or else English = "Outline: No active buffer."
      then
         return Localization.Text ("ui.outline_no_active_buffer_sentence");
      elsif English = "Outline: no project"
        or else English = "Outline: No project"
        or else English = "Outline: no project open"
        or else English = "Outline: No project open"
        or else English = "Outline: No project open."
      then
         return Localization.Text ("ui.outline_no_project_open_sentence");
      elsif English = "Outline: no item selected"
        or else English = "Outline: No item selected"
        or else English = "Outline: No item selected."
        or else English = "Outline: no file selected"
        or else English = "Outline: No file selected"
        or else English = "Outline: No file selected."
      then
         return Localization.Text ("ui.outline_no_file_selected_sentence");
      elsif English = "Outline: outline target unavailable"
        or else English = "Outline: Outline target unavailable"
        or else English = "Outline: Outline target unavailable."
        or else English = "Outline: target no longer exists"
        or else English = "Outline: Target no longer exists"
        or else English = "Outline: Target no longer exists."
      then
         return Localization.Text ("ui.outline_target_no_longer_exists_sentence");
      elsif English = "Outline: not refreshed"
        or else English = "Outline: Not refreshed"
        or else English = "Outline: Not refreshed."
        or else Raw_English = "Outline not refreshed"
        or else Raw_English = "Outline not refreshed."
      then
         return Localization.Text ("ui.outline_not_refreshed_2_sentence");
      elsif English = "Diagnostics: stale targets" then
         return Localization.Text ("ui.diagnostics_target_is_stale_refresh_required");
      elsif English = "Diagnostics: no project"
        or else English = "Diagnostics: No project"
        or else English = "Diagnostics: no project open"
        or else English = "Diagnostics: No project open"
        or else English = "Diagnostics: No project open."
      then
         return Localization.Text ("ui.diagnostics_no_project_open_sentence");
      elsif English = "Diagnostics: no diagnostic selected"
        or else English = "Diagnostics: No diagnostic selected"
        or else English = "Diagnostics: No diagnostic selected."
        or else English = "Diagnostics: no file selected"
        or else English = "Diagnostics: No file selected"
        or else English = "Diagnostics: No file selected."
      then
         return Localization.Text ("ui.diagnostics_no_file_selected_sentence");
      elsif English = "Diagnostics: target file missing"
        or else English = "Diagnostics: Target file missing"
        or else English = "Diagnostics: Target file missing."
        or else English = "Diagnostics: target file missing or unavailable"
        or else English = "Diagnostics: Target file missing or unavailable"
        or else English = "Diagnostics: Target file missing or unavailable."
        or else English = "Diagnostics: diagnostic target file is unavailable"
        or else English = "Diagnostics: Diagnostic target file is unavailable"
        or else English = "Diagnostics: Diagnostic target file is unavailable."
      then
         return Localization.Text ("ui.diagnostics_target_no_longer_exists_sentence");
      elsif English = "Diagnostics: no source target"
        or else English = "Diagnostics: No source target"
        or else English = "Diagnostics: No source target."
        or else English = "Diagnostics: selected diagnostic has no source target"
        or else English = "Diagnostics: Selected diagnostic has no source target"
        or else English = "Diagnostics: Selected diagnostic has no source target."
      then
         return Localization.Text ("ui.diagnostics_selected_diagnostic_has_no_source_target_sentence");
      elsif (English = Localization.English_Of (Editor.Commands.Workflow_Messages.Reason_Target_Stale)
             and then (Raw_English = "candidate must be refreshed"
                       or else Raw_English = "candidate must be refreshed."))
        or else English = "Build: candidate stale"
        or else English = "Build: candidate must be refreshed"
        or else English = "Build: Candidate must be refreshed"
        or else English = "Build: Candidate must be refreshed."
      then
         return Localization.Text ("ui.build_target_is_stale_refresh_required");
      elsif English = "No build candidate selected."
        or else English = "Build: no build candidate selected"
        or else English = "Build: No build candidate selected"
        or else English = "Build: No build candidate selected."
      then
         return Localization.Text ("ui.build_no_build_candidate_selected_sentence");
      elsif English = "No build candidates."
        or else English = "Build: no build candidates"
        or else English = "Build: No build candidates"
        or else English = "Build: No build candidates."
      then
         return Localization.Text ("ui.build_no_build_candidates_sentence");
      elsif English = "Build consent required."
        or else English = "Build: consent required"
        or else English = "Build: Consent required"
        or else English = "Build: Consent required."
      then
         return Localization.Text ("ui.build_consent_required_2_sentence");
      elsif English = "Build consent is stale."
        or else English = "Build: consent stale"
        or else English = "Build: Consent stale"
        or else English = "Build: Consent stale."
      then
         return Localization.Text ("ui.build_consent_is_stale_2");
      elsif English = "No build tool selected."
        or else English = "Build: no build tool selected"
        or else English = "Build: No build tool selected"
        or else English = "Build: No build tool selected."
      then
         return Localization.Text ("ui.build_no_build_tool_selected_sentence");
      elsif English = "No build request ready."
        or else English = "Build: no build request ready"
        or else English = "Build: No build request ready"
        or else English = "Build: No build request ready."
      then
         return Localization.Text ("ui.build_no_build_request_ready_sentence");
      elsif Raw_English = "Build unavailable: no project open"
        or else Raw_English = "Build unavailable: no project open."
        or else Raw_English = "Build unavailable: no project open or no build request ready"
        or else Raw_English = "Build unavailable: no project open or no build request ready."
        or else Raw_English = "Build run unavailable: no project working context selected"
        or else Raw_English = "Build run unavailable: no project working context selected."
        or else Raw_English = "Build working directory is required"
        or else Raw_English = "Build working directory is required."
        or else Raw_English = "No canonical project/workspace context"
        or else Raw_English = "No canonical project/workspace context."
        or else English = "Build: no project"
        or else English = "Build: No project"
        or else English = "Build: no project open"
        or else English = "Build: No project open"
        or else English = "Build: No project open."
      then
         return Localization.Text ("ui.build_no_project_open_sentence");
      elsif English = "Target no longer exists."
        or else English = "Build: target no longer exists"
        or else English = "Build: Target no longer exists"
        or else English = "Build: Target no longer exists."
      then
         return Localization.Text ("ui.build_target_no_longer_exists_sentence");
      elsif English = "Target is outside the current project."
        or else English = "Build: target is outside the current project"
        or else English = "Build: Target is outside the current project"
        or else English = "Build: Target is outside the current project."
      then
         return Localization.Text ("ui.build_target_is_outside_the_current_project_sentence");
      elsif English = "No build output captured."
        or else English = "Build: output unavailable"
        or else English = "Build: Output unavailable"
        or else English = "Build: Output unavailable."
        or else English = "Build: no build output captured"
        or else English = "Build: No build output captured"
        or else English = "Build: No build output captured."
      then
         return Localization.Text ("ui.build_no_build_output_captured_sentence");
      elsif English = "No stdout captured."
        or else English = "Build: no standard output captured"
        or else English = "Build: No standard output captured"
        or else English = "Build: No standard output captured."
        or else English = "Build: no stdout captured"
        or else English = "Build: No stdout captured"
        or else English = "Build: No stdout captured."
      then
         return Localization.Text ("ui.build_no_stdout_captured_sentence");
      elsif English = "No stderr captured."
        or else English = "Build: no standard error captured"
        or else English = "Build: No standard error captured"
        or else English = "Build: No standard error captured."
        or else English = "Build: no stderr captured"
        or else English = "Build: No stderr captured"
        or else English = "Build: No stderr captured."
      then
         return Localization.Text ("ui.build_no_stderr_captured_sentence");
      elsif English = "Build execution is unavailable."
        or else English = "Build: execution unavailable"
        or else English = "Build: Execution unavailable"
        or else English = "Build: Execution unavailable."
      then
         return Localization.Text ("ui.build_execution_unavailable_sentence");
      elsif English = "File Tree: stale node" then
         return Localization.Text ("ui.file_tree_target_is_stale_refresh_required_2");
      elsif English = "File Tree: no node selected"
        or else English = "File Tree: No node selected"
        or else English = "File Tree: No node selected."
        or else English = "File Tree: no file selected"
        or else English = "File Tree: No file selected"
        or else English = "File Tree: No file selected."
      then
         return Localization.Text ("ui.file_tree_no_file_selected_sentence");
      elsif English = "File Tree: target path is outside the project"
        or else English = "File Tree: Target path is outside the project"
        or else English = "File Tree: Target path is outside the project."
        or else English = "File Tree: target is outside the current project"
        or else English = "File Tree: Target is outside the current project"
        or else English = "File Tree: Target is outside the current project."
      then
         return Localization.Text ("ui.file_tree_target_is_outside_the_current_project_sentence");
      elsif English = "File Tree: dirty buffer file cannot be deleted"
        or else English = "File Tree: Dirty buffer file cannot be deleted"
        or else English = "File Tree: Dirty buffer file cannot be deleted."
        or else English = "File Tree: dirty buffer preserved"
        or else English = "File Tree: Dirty buffer preserved"
        or else English = "File Tree: Dirty buffer preserved."
      then
         return Localization.Text ("ui.file_tree_dirty_buffer_preserved_sentence");
      elsif Raw_English = "File Tree unavailable: no project open"
        or else Raw_English = "File Tree unavailable: no project open."
        or else English = "File Tree: no project"
        or else English = "File Tree: No project"
        or else English = "File Tree: no project open"
        or else English = "File Tree: No project open"
        or else English = "File Tree: No project open."
      then
         return Localization.Text ("ui.file_tree_no_project_open_sentence");
      elsif English = "Workspace: no state"
        or else English = "Workspace: No state"
        or else English = "Workspace: No state."
      then
         return Localization.Text ("ui.workspace_no_workspace_state");
      elsif English = "No workspace restored."
        or else English = "Workspace: no workspace restored"
        or else English = "Workspace: No workspace restored"
        or else English = "Workspace: No workspace restored."
      then
         return Localization.Text ("ui.workspace_no_workspace_restored_sentence");
      elsif Raw_English = "Workspace: Cannot restore workspace with unsaved changes"
        or else Raw_English = "Workspace: Cannot restore workspace with unsaved changes."
        or else English = "Workspace: unsaved changes require confirmation"
        or else English = "Workspace: Unsaved changes require confirmation"
        or else English = "Workspace: Unsaved changes require confirmation."
      then
         return Localization.Text ("ui.workspace_unsaved_changes_require_confirmation_sentence");
      elsif English = "Workspace restored."
        or else English = "Workspace: Restored"
        or else English = "Workspace: Restored."
        or else English = "Workspace: Workspace restored"
        or else English = "Workspace: Workspace restored."
      then
         return Localization.Text ("ui.workspace_restored_2_sentence");
      elsif English = "Workspace restored with missing entries skipped."
        or else English = "Workspace: restored with missing entries skipped"
        or else English = "Workspace: Restored with missing entries skipped"
        or else English = "Workspace: Restored with missing entries skipped."
      then
         return Localization.Text ("ui.workspace_restored_with_missing_entries_skipped_2_sentence");
      elsif English = "Recent Projects: no recent project"
        or else English = "Recent Projects: No recent project"
        or else English = "Recent Projects: No recent project."
      then
         return Localization.Text ("ui.recent_projects_no_recent_project_sentence");
      elsif English = "No recent projects."
        or else English = "Recent Projects: no recent projects"
        or else English = "Recent Projects: No recent projects"
        or else English = "Recent Projects: No recent projects."
      then
         return Localization.Text ("ui.recent_projects_no_recent_projects_sentence");
      elsif English = "Recent Projects loaded with invalid entries ignored."
        or else English = "Recent Projects: loaded with invalid entries ignored"
        or else English = "Recent Projects: Loaded with invalid entries ignored"
        or else English = "Recent Projects: Invalid entries ignored"
        or else English = "Recent Projects: Invalid entries ignored."
      then
         return Localization.Text ("ui.recent_projects_invalid_entries_ignored_sentence");
      elsif English = "Ready with configuration warnings."
        or else English = "Startup: ready with configuration warnings"
        or else English = "Startup: Ready with configuration warnings"
        or else English = "Startup: Ready with configuration warnings."
      then
         return Localization.Text ("ui.startup_ready_with_configuration_warnings_sentence");
      elsif English = "Ready with workspace project unavailable."
        or else English = "Startup: ready with workspace project unavailable"
        or else English = "Startup: Ready with workspace project unavailable"
        or else English = "Startup: Ready with workspace project unavailable."
      then
         return Localization.Text ("ui.startup_ready_with_workspace_project_unavailable_sentence");
      elsif English = "Settings file is invalid."
        or else Raw_English = "Settings: Settings file has an invalid format"
        or else Raw_English = "Settings: Settings file has an invalid format."
        or else English = "Settings: settings file is invalid"
        or else English = "Settings: Settings file is invalid"
        or else English = "Settings: Settings file is invalid."
      then
         return Localization.Text ("ui.settings_file_is_invalid_2");
      elsif English = "Settings loaded with invalid values reset to defaults."
        or else Raw_English = "Settings loaded with invalid values reset to defaults"
        or else Raw_English = "Settings loaded with invalid values reset to defaults."
        or else English = "Settings: settings loaded with invalid values reset to defaults"
        or else English = "Settings: Settings loaded with invalid values reset to defaults"
        or else English = "Settings: Settings loaded with invalid values reset to defaults."
      then
         return Localization.Text ("ui.settings_invalid_values_reset_to_defaults");
      elsif English = "Invalid setting value."
        or else Raw_English = "Settings: Setting value is invalid"
        or else Raw_English = "Settings: Setting value is invalid."
        or else English = "Settings: invalid setting value"
        or else English = "Settings: Invalid setting value"
        or else English = "Settings: Invalid setting value."
      then
         return Localization.Text ("ui.settings_invalid_setting_value_sentence");
      elsif English = "Settings: selected setting is not editable"
        or else English = "Settings: Selected setting is not editable"
        or else English = "Settings: Selected setting is not editable."
      then
         return Localization.Text ("ui.settings_selected_setting_is_not_editable_sentence");
      elsif English = "Default keybindings active."
        or else Raw_English = "Keybindings: Keybindings file malformed; default keybindings active"
        or else Raw_English = "Keybindings: Keybindings file malformed; default keybindings active."
        or else English = "Keybindings: default keybindings active"
        or else English = "Keybindings: Default keybindings active"
        or else English = "Keybindings: Default keybindings active."
      then
         return Localization.Text ("ui.keybindings_default_keybindings_active_sentence");
      elsif English = "Keybindings loaded with rejected bindings."
        or else Raw_English = "Keybindings: Keybindings loaded with ignored invalid entries"
        or else Raw_English = "Keybindings: Keybindings loaded with ignored invalid entries."
        or else English = "Keybindings: keybindings loaded with rejected bindings"
        or else English = "Keybindings: Keybindings loaded with rejected bindings"
        or else English = "Keybindings: Keybindings loaded with rejected bindings."
      then
         return Localization.Text ("ui.keybindings_rejected_invalid_bindings");
      elsif English = "Shortcut is already assigned."
        or else Raw_English = "Keybindings: Keybinding conflict: shortcut already assigned"
        or else Raw_English = "Keybindings: Keybinding conflict: shortcut already assigned."
        or else English = "Keybindings: shortcut is already assigned"
        or else English = "Keybindings: Shortcut is already assigned"
        or else English = "Keybindings: Shortcut is already assigned."
      then
         return Localization.Text ("ui.keybindings_shortcut_is_already_assigned_sentence");
      elsif English = "Selected command is not bindable."
        or else Raw_English = "Keybindings: Command is not bindable"
        or else Raw_English = "Keybindings: Command is not bindable."
        or else English = "Keybindings: selected command is not bindable"
        or else English = "Keybindings: Selected command is not bindable"
        or else English = "Keybindings: Selected command is not bindable."
      then
         return Localization.Text ("ui.keybindings_selected_command_is_not_bindable_sentence");
      elsif English = "Reset all configuration requires confirmation."
        or else Ada.Strings.Fixed.Index
          (Raw_Text, "Configuration: Reset all configuration requested.") = Raw_Text'First
        or else English = "Configuration: reset all configuration requires confirmation"
        or else English = "Configuration: Reset all configuration requires confirmation"
        or else English = "Configuration: Reset all configuration requires confirmation."
      then
         return Localization.Text ("ui.configuration_reset_all_requires_confirmation");
      elsif English = "All configuration domains reset."
        or else Raw_English = "All configuration domains reset after explicit confirmation"
        or else Raw_English = "All configuration domains reset after explicit confirmation."
        or else English = "Configuration: all configuration domains reset"
        or else English = "Configuration: All configuration domains reset"
        or else English = "Configuration: All configuration domains reset."
      then
         return Localization.Text ("ui.configuration_all_domains_reset");
      elsif English = "No matching commands."
        or else Ada.Strings.Fixed.Index
          (Raw_Text, "Command Palette: No commands match") = Raw_Text'First
        or else English = "Command Palette: no matching commands"
        or else English = "Command Palette: No matching commands"
        or else English = "Command Palette: No matching commands."
      then
         return Localization.Text ("ui.command_palette_no_matching_commands_sentence");
      elsif English = "No matching available commands."
        or else Ada.Strings.Fixed.Index
          (Raw_Text, "Command Palette: No available commands match") = Raw_Text'First
        or else English = "Command Palette: no matching available commands"
        or else English = "Command Palette: No matching available commands"
        or else English = "Command Palette: No matching available commands."
      then
         return Localization.Text ("ui.command_palette_no_matching_available_commands_sentence");
      elsif English = "No available commands."
        or else English = "Command Palette: no available commands"
        or else English = "Command Palette: No available commands"
        or else English = "Command Palette: No available commands."
      then
         return Localization.Text ("ui.command_palette_no_available_commands_sentence");
      elsif English = "No command selected."
        or else English = "Command Palette: no command selected"
        or else English = "Command Palette: No command selected"
        or else English = "Command Palette: No command selected."
      then
         return Localization.Text ("ui.command_palette_no_command_selected_sentence");
      elsif English = "Command Palette closed."
        or else Raw_English = "Command Palette: Command Palette is closed"
        or else Raw_English = "Command Palette: Command Palette is closed."
        or else English = "Command Palette: command palette closed"
        or else English = "Command Palette: Command Palette closed"
        or else English = "Command Palette: Command Palette closed."
      then
         return Localization.Text ("ui.command_palette_closed_2");
      elsif Raw_English = "Clipboard: No selection"
        or else Raw_English = "Clipboard: No selection."
        or else Raw_English = "Clipboard: No selected text"
        or else Raw_English = "Clipboard: No selected text."
        or else English = "Clipboard: no selected text"
        or else English = "Clipboard: No selected text"
        or else English = "Clipboard: No selected text."
      then
         return Localization.Text ("ui.clipboard_no_selected_text_sentence");
      elsif Raw_English = "Clipboard: No clipboard to clear"
        or else Raw_English = "Clipboard: No clipboard to clear."
        or else Raw_English = "Clipboard: Clipboard is empty"
        or else Raw_English = "Clipboard: Clipboard is empty."
        or else English = "Clipboard: empty"
        or else English = "Clipboard: Empty"
        or else English = "Clipboard: Empty."
      then
         return Localization.Text ("ui.clipboard_empty_sentence");
      elsif Raw_English = "Clipboard: Invalid selection"
        or else Raw_English = "Clipboard: Invalid selection."
        or else English = "Clipboard: invalid selection"
        or else English = "Clipboard: Invalid selection"
        or else English = "Clipboard: Invalid selection."
      then
         return Localization.Text ("ui.clipboard_invalid_selection_sentence");
      elsif English = "Bookmarks: no bookmarks"
        or else English = "Bookmarks: No bookmarks"
        or else English = "Bookmarks: No bookmarks."
      then
         return Localization.Text ("ui.bookmarks_no_bookmarks_sentence");
      elsif English = "Bookmarks: bookmark target unavailable"
        or else English = "Bookmarks: Bookmark target unavailable"
        or else English = "Bookmarks: Bookmark target unavailable."
        or else English = "Bookmarks: target no longer exists"
        or else English = "Bookmarks: Target no longer exists"
        or else English = "Bookmarks: Target no longer exists."
      then
         return Localization.Text ("ui.bookmarks_target_no_longer_exists_sentence");
      elsif English = "Buffer List: no next buffer"
        or else English = "Buffer List: No next buffer"
        or else English = "Buffer List: No next buffer."
      then
         return Localization.Text ("ui.buffer_list_no_next_buffer_sentence");
      elsif English = "Buffer List: no previous buffer"
        or else English = "Buffer List: No previous buffer"
        or else English = "Buffer List: No previous buffer."
      then
         return Localization.Text ("ui.buffer_list_no_previous_buffer_sentence");
      elsif English = "Buffer List: no matching buffers"
        or else English = "Buffer List: No matching buffers"
        or else English = "Buffer List: No matching buffers."
        or else English = "Buffer List: no matching open buffers"
        or else English = "Buffer List: No matching open buffers"
        or else English = "Buffer List: No matching open buffers."
      then
         return Localization.Text ("ui.buffer_list_no_matching_open_buffers_sentence");
      elsif English = "Buffer List: no pending marked targets"
        or else English = "Buffer List: No pending marked targets"
        or else English = "Buffer List: No pending marked targets."
        or else English = "Buffer List: no pending close targets"
        or else English = "Buffer List: No pending close targets"
        or else English = "Buffer List: No pending close targets."
      then
         return Localization.Text ("ui.buffer_list_no_pending_close_targets_sentence");
      elsif English = "Buffer List: no dirty-prune preview targets"
        or else English = "Buffer List: No dirty-prune preview targets"
        or else English = "Buffer List: No dirty-prune preview targets."
      then
         return Localization.Text ("ui.buffer_list_no_dirty_prune_preview_targets_sentence");
      elsif English = "Buffer List: no marked buffers"
        or else English = "Buffer List: No marked buffers"
        or else English = "Buffer List: No marked buffers."
      then
         return Localization.Text ("ui.buffer_list_no_marked_buffers_sentence");
      elsif English = "Buffer List: no removed dirty-prune apply targets"
        or else English = "Buffer List: No removed dirty-prune apply targets"
        or else English = "Buffer List: No removed dirty-prune apply targets."
      then
         return Localization.Text ("ui.buffer_list_no_removed_dirty_prune_apply_targets_sentence");
      elsif English = "Buffer List: no pruned pending close targets"
        or else English = "Buffer List: No pruned pending close targets"
        or else English = "Buffer List: No pruned pending close targets."
      then
         return Localization.Text ("ui.buffer_list_no_pruned_pending_close_targets_sentence");
      elsif English = "Buffer List: selected row is not a buffer"
        or else English = "Buffer List: Selected row is not a buffer"
        or else English = "Buffer List: Selected row is not a buffer."
      then
         return Localization.Text ("ui.buffer_list_selected_row_is_not_a_buffer_sentence");
      else
         return Text;
      end if;
   end Status_Segment_Text;

   function Outcome_Class_From_Severity
     (Severity : Unbounded_String) return String
   is
      Text : constant String := To_String (Severity);
   begin
      if Text = "success" or else Text = "ok" then
         return Localization.Text ("ui.success");
      elsif Text = "unavailable" or else Text = "warn"
        or else Text = "warning"
      then
         return Localization.Text ("ui.unavailable_2");
      elsif Text = "failed" or else Text = "failure" or else Text = "error" then
         return Localization.Text ("ui.failed");
      elsif Text = "cancelled" or else Text = "canceled" then
         return Localization.Text ("ui.cancelled");
      elsif Text = "pending" then
         return Localization.Text ("ui.pending");
      else
         return Localization.Text ("ui.info_2");
      end if;
   end Outcome_Class_From_Severity;

   function Is_Priority_Feedback
     (Severity : Unbounded_String) return Boolean
   is
      --  The severity token itself: the class Outcome_Class_From_Severity
      --  shows is in the user's words.
      Text : constant String := To_String (Severity);
   begin
      return Text = "unavailable" or else Text = "warn" or else Text = "warning"
        or else Text = "failed" or else Text = "failure" or else Text = "error";
   end Is_Priority_Feedback;

   function Field_Or_Fallback
     (Value    : Unbounded_String;
      Fallback : String) return String
   is
   begin
      if Length (Value) = 0 then
         return Fallback;
      else
         return Segment_Text (Value);
      end if;
   end Field_Or_Fallback;

   function Format_Left
     (Snapshot : Status_Bar_Snapshot) return String
   is
      Name : constant String :=
        (if not Snapshot.Has_Active_Buffer
           or else Localization.English_Of (To_String (Snapshot.Buffer_Kind_Label)) = "No buffer"
           or else Localization.English_Of (To_String (Snapshot.File_State_Label)) = "Unavailable"
         then Localization.Text ("ui.no_active_buffer_sentence")
         elsif Length (Snapshot.File_Label) > 0
         then Segment_Text (Snapshot.File_Label)
         elsif Length (Snapshot.File_Name) = 0
         then Localization.Text ("ui.untitled")
         else Segment_Text (Snapshot.File_Name));
      Kind_Text : constant String :=
        (if Length (Snapshot.Buffer_Kind_Label) = 0
         then ""
         else " | " & Segment_Text (Snapshot.Buffer_Kind_Label));
      State_Text : constant String :=
        (if Length (Snapshot.File_State_Label) = 0
         then ""
         else " | " & Status_Segment_Text (Snapshot.File_State_Label));
      Dirty_Text : constant String :=
        (if Snapshot.Is_Dirty then " *" else "");
      Dirty_Label_Text : constant String :=
        (if Length (Snapshot.Dirty_State_Label) = 0
         then ""
         else " | " & Status_Segment_Text (Snapshot.Dirty_State_Label));
   begin
      return Name & Dirty_Text & Kind_Text & State_Text & Dirty_Label_Text;
   end Format_Left;

   function Status_Message_Kind_For
     (Label : Unbounded_String) return Status_Message_Kind
   is
      Text : constant String := Localization.English_Of (Status_Segment_Text (Label));
   begin
      if Text = "Search: Target is stale; refresh required."
        or else Text = "Build: Target is stale; refresh required."
        or else Text = "Diagnostics: Target is stale; refresh required."
        or else Text = "Replace: Target is stale; refresh required."
      then
         return Status_Message_Search_Target_Stale;
      elsif Text = "Search: No search query."
        or else Text = "Find: No search query."
      then
         return Status_Message_Find_No_Query;
      elsif Text = "Search: No search results."
        or else Text = "Find: No matches."
      then
         return Status_Message_Find_No_Matches;
      elsif Text = "Quick Open: No matches."
      then
         return Status_Message_Quick_Open_No_Matches;
      elsif Text = "Quick Open: No project open."
      then
         return Status_Message_Quick_Open_No_Project;
      elsif Text = "Outline: Not refreshed."
      then
         return Status_Message_Outline_Not_Refreshed;
      elsif Text = "Build: failed"
        or else Text = "Build: Build failed"
      then
         return Status_Message_Build_Failed;
      elsif Text = "Build: succeeded"
        or else Text = "Build: ready"
        or else Text = "Build: Ready"
        or else Text = "Build: Ready."
        or else Text = "Build: No build request ready."
        or else Text = "Build: Execution unavailable."
      then
         return Status_Message_Build_Ready;
      elsif Text = "File Tree: No project open."
      then
         return Status_Message_File_Tree_No_Project;
      elsif Text = "Workspace: No workspace state."
        or else Text = "Workspace: No workspace restored."
      then
         return Status_Message_Workspace_No_Restore;
      elsif Text = "Workspace: Restored."
        or else Text = "Workspace: Workspace restored."
      then
         return Status_Message_Workspace_Restored;
      elsif Text = "Workspace: Partial restore."
        or else Text = "Workspace: Restored with missing entries skipped."
      then
         return Status_Message_Workspace_Partial_Restore;
      elsif Text = "Workspace: Unsaved confirmation."
      then
         return Status_Message_Workspace_Unsaved_Confirmation;
      elsif Text = "Recent Projects: No recent project."
        or else Text = "Recent Projects: No recent projects."
      then
         return Status_Message_Recent_Projects_None;
      else
         return Status_Message_Other;
      end if;
   end Status_Message_Kind_For;

   function Status_Build_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Build_Status_Kind /= Status_Message_Other then
         return Snapshot.Build_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Build_Status_Label);
      end if;
   end Status_Build_Message_Kind;

   function Status_Diagnostics_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Diagnostics_Status_Kind /= Status_Message_Other then
         return Snapshot.Diagnostics_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Diagnostics_Status_Label);
      end if;
   end Status_Diagnostics_Message_Kind;

   function Status_Search_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Search_Status_Kind /= Status_Message_Other then
         return Snapshot.Search_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Search_Status_Label);
      end if;
   end Status_Search_Message_Kind;

   function Status_Quick_Open_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Quick_Open_Status_Kind /= Status_Message_Other then
         return Snapshot.Quick_Open_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Quick_Open_Status_Label);
      end if;
   end Status_Quick_Open_Message_Kind;

   function Status_File_Tree_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.File_Tree_Status_Kind /= Status_Message_Other then
         return Snapshot.File_Tree_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.File_Tree_Status_Label);
      end if;
   end Status_File_Tree_Message_Kind;

   function Status_Workspace_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Workspace_Status_Kind /= Status_Message_Other then
         return Snapshot.Workspace_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Workspace_Status_Label);
      end if;
   end Status_Workspace_Message_Kind;

   function Status_Outline_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Outline_Status_Kind /= Status_Message_Other then
         return Snapshot.Outline_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Outline_Status_Label);
      end if;
   end Status_Outline_Message_Kind;

   function Status_Recent_Projects_Message_Kind
     (Snapshot : Status_Bar_Snapshot) return Status_Message_Kind
   is
   begin
      if Snapshot.Recent_Projects_Status_Kind /= Status_Message_Other then
         return Snapshot.Recent_Projects_Status_Kind;
      else
         return Status_Message_Kind_For (Snapshot.Recent_Projects_Status_Label);
      end if;
   end Status_Recent_Projects_Message_Kind;

end Editor.Status_Bar.Text_Format;
