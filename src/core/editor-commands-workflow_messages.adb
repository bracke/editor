with Editor.Command_Ids; use Editor.Command_Ids;
with Ada.Strings.Fixed;
with Editor.Localization;

package body Editor.Commands.Workflow_Messages is

   function Normalize_Workflow_Message
     (Text : String) return String
   is
      --  The message as its English reads: the variants folded below are
      --  recognized by what they say, in whatever language they are shown.
      Trimmed : constant String :=
        Localization.English_Of (Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both));
   begin
      if Trimmed = "No project open"
        or else Trimmed = "No project open."
        or else Trimmed = "No project"
        or else Trimmed = "No project."
        or else Trimmed = "No project open for build candidates"
        or else Trimmed = "No project open for build candidates."
        or else Trimmed = "Build unavailable: no project open"
        or else Trimmed = "Build unavailable: no project open."
        or else Trimmed = "Project Search - No project open"
        or else Trimmed = "Project Search - No project open."
        or else Trimmed = "File Tree unavailable: no project open"
        or else Trimmed = "File Tree unavailable: no project open."
        or else Trimmed = "Quick Open unavailable: no project open"
        or else Trimmed = "Quick Open unavailable: no project open."
        or else Trimmed = "Project Search unavailable: no project open"
        or else Trimmed = "Project Search unavailable: no project open."
        or else Trimmed = "Build unavailable: no project open or no build request ready"
        or else Trimmed = "Build unavailable: no project open or no build request ready."
      then
         return Localization.Text ("ui.no_project_open_sentence");
      elsif Trimmed = "No active buffer"
        or else Trimmed = "No active buffer."
        or else Trimmed = "No active buffer available for saving"
        or else Trimmed = "No active buffer available for saving."
        or else Trimmed = "Outline unavailable: no active buffer"
        or else Trimmed = "Outline unavailable: no active buffer."
        or else Trimmed = "Search Results: no active buffer"
        or else Trimmed = "Search Results: no active buffer."
        or else Trimmed = "Bookmark unavailable: no active buffer"
        or else Trimmed = "Bookmark unavailable: no active buffer."
      then
         return Localization.Text ("ui.no_active_buffer_sentence");
      elsif Trimmed = "No buffer selected"
        or else Trimmed = "No buffer selected."
      then
         return Localization.Text ("ui.no_buffer_selected_sentence");
      elsif Trimmed = "No selection"
        or else Trimmed = "No selection."
        or else Trimmed = "No selected text"
        or else Trimmed = "No selected text."
      then
         return Localization.Text ("ui.no_selected_text");
      elsif Trimmed = "Clipboard is empty"
        or else Trimmed = "Clipboard is empty."
        or else Trimmed = "No clipboard to clear"
        or else Trimmed = "No clipboard to clear."
      then
         return Localization.Text ("ui.clipboard_is_empty");
      elsif Trimmed = "Invalid selection"
        or else Trimmed = "Invalid selection."
      then
         return Localization.Text ("ui.invalid_selection");
      elsif Trimmed = "No open buffers"
        or else Trimmed = "No open buffers."
        or else Trimmed = "No buffers open"
        or else Trimmed = "No buffers open."
      then
         return Localization.Text ("ui.no_buffers_open_sentence");
      elsif Trimmed = "No matching open buffers"
        or else Trimmed = "No matching open buffers."
        or else Trimmed = "No matching buffers"
        or else Trimmed = "No matching buffers."
      then
         return Localization.Text ("ui.no_matching_open_buffers_sentence");
      elsif Trimmed = "No matches"
        or else Trimmed = "No matches."
      then
         return Localization.Text ("ui.no_matches");
      elsif Trimmed = "No marked buffers"
        or else Trimmed = "No marked buffers."
      then
         return Localization.Text ("ui.no_marked_buffers_sentence");
      elsif Trimmed = "No pending close targets"
        or else Trimmed = "No pending close targets."
        or else Trimmed = "No pending marked targets"
        or else Trimmed = "No pending marked targets."
      then
         return Localization.Text ("ui.no_pending_close_targets_sentence");
      elsif Trimmed = "No pruned pending close targets"
        or else Trimmed = "No pruned pending close targets."
      then
         return Localization.Text ("ui.no_pruned_pending_close_targets_sentence");
      elsif Trimmed = "No dirty pending close targets"
        or else Trimmed = "No dirty pending close targets."
      then
         return Localization.Text ("ui.no_dirty_pending_close_targets");
      elsif Trimmed = "No dirty-prune preview targets"
        or else Trimmed = "No dirty-prune preview targets."
      then
         return Localization.Text ("ui.no_dirty_prune_preview_targets_sentence");
      elsif Trimmed = "No removed dirty-prune preview targets"
        or else Trimmed = "No removed dirty-prune preview targets."
      then
         return Localization.Text ("ui.no_removed_dirty_prune_preview_targets");
      elsif Trimmed = "No dirty-prune apply targets"
        or else Trimmed = "No dirty-prune apply targets."
      then
         return Localization.Text ("ui.no_dirty_prune_apply_targets_sentence");
      elsif Trimmed = "No removed dirty-prune apply targets"
        or else Trimmed = "No removed dirty-prune apply targets."
      then
         return Localization.Text ("ui.no_removed_dirty_prune_apply_targets_sentence");
      elsif Trimmed = "Only one buffer open"
        or else Trimmed = "Only one buffer open."
      then
         return Localization.Text ("ui.no_other_buffer");
      elsif Trimmed = "No next buffer"
        or else Trimmed = "No next buffer."
      then
         return Localization.Text ("ui.no_next_buffer_sentence");
      elsif Trimmed = "No previous buffer"
        or else Trimmed = "No previous buffer."
      then
         return Localization.Text ("ui.no_previous_buffer_sentence");
      elsif Trimmed = "Selected row is not a buffer"
        or else Trimmed = "Selected row is not a buffer."
      then
         return Localization.Text ("ui.selected_row_is_not_a_buffer_sentence");
      elsif Trimmed = "No File Tree node selected"
        or else Trimmed = "No File Tree node selected."
        or else Trimmed = "No file tree node selected"
        or else Trimmed = "No file tree node selected."
        or else Trimmed = "File Tree unavailable: no item selected"
        or else Trimmed = "File Tree unavailable: no item selected."
      then
         return Localization.Text ("ui.no_file_selected_sentence");
      elsif Trimmed = "No diagnostic selected"
        or else Trimmed = "No diagnostic selected."
      then
         return Localization.Text ("ui.no_diagnostic_selected");
      elsif Trimmed = "No search result selected"
        or else Trimmed = "No search result selected."
      then
         return Localization.Text ("ui.no_search_result_selected_sentence");
      elsif Trimmed = "No outline item selected"
        or else Trimmed = "No outline item selected."
      then
         return Localization.Text ("ui.no_outline_item_selected_sentence");
      elsif Trimmed = "No outline items item selected"
        or else Trimmed = "No outline items item selected."
        or else Trimmed = "Outline unavailable: no item selected"
        or else Trimmed = "Outline unavailable: no item selected."
      then
         return Localization.Text ("ui.no_file_selected_sentence");
      elsif Trimmed = "No file selected"
        or else Trimmed = "No file selected."
        or else Trimmed = "No Quick Open selection"
        or else Trimmed = "No Quick Open selection."
        or else Trimmed = "No Quick Open match selected"
        or else Trimmed = "No Quick Open match selected."
        or else Trimmed = "No Quick Open result selected"
        or else Trimmed = "No Quick Open result selected."
        or else Trimmed = "No result selected"
        or else Trimmed = "No result selected."
        or else Trimmed = "Search Results: no selected result"
        or else Trimmed = "Search Results: no selected result."
        or else Trimmed = "No item selected"
        or else Trimmed = "No item selected."
        or else Trimmed = "No replacement selected"
        or else Trimmed = "No replacement selected."
        or else Trimmed = "Quick Open unavailable: no item selected"
        or else Trimmed = "Quick Open unavailable: no item selected."
        or else Trimmed = "Project Search unavailable: no item selected"
        or else Trimmed = "Project Search unavailable: no item selected."
        or else Trimmed = "Diagnostics unavailable: no item selected"
        or else Trimmed = "Diagnostics unavailable: no item selected."
      then
         return Localization.Text ("ui.no_file_selected_sentence");
      elsif Trimmed = "No project search query"
        or else Trimmed = "No project search query."
        or else Trimmed = "No search query"
        or else Trimmed = "No search query."
        or else Trimmed = "Search Results: no query"
        or else Trimmed = "Search Results: no query."
      then
         return Localization.Text ("ui.no_search_query_sentence");
      elsif Trimmed = "No project search results"
        or else Trimmed = "No project search results."
      then
         return Localization.Text ("ui.no_project_search_results");
      elsif Trimmed = "No project search"
        or else Trimmed = "No search results"
        or else Trimmed = "No search results."
        or else Trimmed = "No matches found"
        or else Trimmed = "No matches found."
        or else Trimmed = "Project search completed: no matches"
        or else Trimmed = "Project search completed: no matches."
        or else Trimmed = "Search Results: no matches"
        or else Trimmed = "Search Results: no matches."
      then
         return Localization.Text ("ui.no_search_results_sentence");
      elsif Trimmed = "Project Search shown"
        or else Trimmed = "Project Search shown."
      then
         return Localization.Text ("ui.project_search_shown_sentence");
      elsif Trimmed = "Project Search hidden"
        or else Trimmed = "Project Search hidden."
      then
         return Localization.Text ("ui.project_search_hidden_sentence");
      elsif Trimmed = "Invalid Project Search scope"
        or else Trimmed = "Invalid Project Search scope."
        or else Trimmed = "Invalid Project Search include filter"
        or else Trimmed = "Invalid Project Search include filter."
        or else Trimmed = "Invalid Project Search exclude filter"
        or else Trimmed = "Invalid Project Search exclude filter."
      then
         return Localization.Text ("ui.invalid_project_search_filter");
      elsif Trimmed = "No Project Search kind filter to clear"
        or else Trimmed = "No Project Search kind filter to clear."
        or else Trimmed = "No Project Search scope to clear"
        or else Trimmed = "No Project Search scope to clear."
        or else Trimmed = "No Project Search include filter to clear"
        or else Trimmed = "No Project Search include filter to clear."
      then
         return Localization.Text ("ui.no_project_search_filter_to_clear");
      elsif Trimmed = "No replacement preview"
        or else Trimmed = "No replacement preview."
      then
         return Localization.Text ("ui.no_replacement_preview_sentence");
      elsif Trimmed = Localization.English_Of (Reason_Project_Search_Result_Stale)
        or else Trimmed = "Search result is stale; rerun search"
        or else Trimmed = Localization.English_Of (Reason_Search_Result_Stale_Rerun)
        or else Trimmed = "Replacement target changed; rerun search"
        or else Trimmed = "Replacement target changed; rerun search."
        or else Trimmed = "Search results are stale"
        or else Trimmed = "Search results are stale."
        or else Trimmed = "Search results are stale; rerun search."
        or else Trimmed = Localization.English_Of (Reason_Replacement_Preview_Stale)
        or else Trimmed = "Replacement preview is stale."
        or else Trimmed = Localization.English_Of (Reason_Selected_Replacement_Stale)
        or else Trimmed = "Selected replacement is stale."
        or else Trimmed = "Selected result is stale."
        or else Trimmed = "Quick Open result is stale."
        or else Trimmed = "Quick Open result is stale"
        or else Trimmed = "Outline is stale; refresh required."
        or else Trimmed = "Outline is stale; refresh required"
        or else Trimmed = "Outline may be stale; refresh Outline before navigating."
        or else Trimmed = "File Tree target is stale; refresh required."
        or else Trimmed = "File Tree target is stale; refresh required"
        or else Trimmed = "Some diagnostics may be stale."
        or else Trimmed = "Some diagnostics may be stale"
        or else Trimmed = "Selected build candidate is stale."
        or else Trimmed = "Selected build candidate is stale"
        or else Trimmed = "Selected build candidate is stale after refresh; select a build candidate and acknowledge consent again"
        or else Trimmed = "Build run unavailable: selected build candidate is stale"
        or else Trimmed = "Build run unavailable: selected build candidate is stale."
        or else Trimmed = "candidate must be refreshed"
        or else Trimmed = "candidate must be refreshed."
      then
         return Reason_Target_Stale;
      elsif Trimmed = "Selected buffer is no longer open"
        or else Trimmed = "Selected buffer is no longer open."
      then
         return Localization.Text ("ui.selected_buffer_is_no_longer_open");
      elsif Trimmed = "Selected file is no longer in project"
        or else Trimmed = "Selected file is no longer in project."
        or else Trimmed = "File no longer exists"
        or else Trimmed = "File no longer exists."
        or else Trimmed = "Target no longer exists"
        or else Trimmed = "Target no longer exists."
        or else Trimmed = "Search target no longer exists"
        or else Trimmed = "Search target no longer exists."
        or else Trimmed = "Search result target unavailable"
        or else Trimmed = "Search result target unavailable."
        or else Trimmed = "Outline target unavailable"
        or else Trimmed = "Outline target unavailable."
        or else Trimmed = "Diagnostic target file is unavailable"
        or else Trimmed = "Diagnostic target file is unavailable."
        or else Trimmed = "Target file missing"
        or else Trimmed = "Target file missing."
        or else Trimmed = "Target file missing or unavailable"
        or else Trimmed = "Target file missing or unavailable."
        or else Trimmed = "candidate path missing or unavailable"
        or else Trimmed = "candidate path missing or unavailable."
        or else Trimmed = "Replacement target is unavailable"
        or else Trimmed = "Replacement target is unavailable."
        or else Trimmed = "Replacement target no longer exists"
        or else Trimmed = "Replacement target no longer exists."
      then
         return Reason_Target_Missing;
      elsif Trimmed = "Target line unavailable"
        or else Trimmed = "Target line unavailable."
        or else Trimmed = "Target line is unavailable"
        or else Trimmed = "Target line is unavailable."
        or else Trimmed = "Search target line is unavailable"
        or else Trimmed = "Search target line is unavailable."
        or else Trimmed = "Diagnostic target line is unavailable"
        or else Trimmed = "Diagnostic target line is unavailable."
      then
         return Reason_Target_Line_Unavailable;
      elsif Trimmed = "Diagnostic target column is outside the line"
        or else Trimmed = "Diagnostic target column is outside the line."
      then
         return Reason_Diagnostic_Target_Column_Outside_Line;
      elsif Trimmed = "Target is outside the current project"
        or else Trimmed = "Target is outside the current project."
        or else Trimmed = "Target path is outside the project"
        or else Trimmed = "Target path is outside the project."
        or else Trimmed = "Target outside project"
        or else Trimmed = "Target outside project."
        or else Trimmed = "target outside project"
        or else Trimmed = "target outside project."
        or else Trimmed = "Active file is outside the current project"
        or else Trimmed = "Active file is outside the current project."
        or else Trimmed = "Replacement target is outside project"
        or else Trimmed = "Replacement target is outside project."
        or else Trimmed = "candidate path outside project root"
        or else Trimmed = "candidate path outside project root."
        or else Trimmed = "Build working directory is rejected"
        or else Trimmed = "Build working directory is rejected."
      then
         return Localization.Text ("ui.target_is_outside_the_current_project_sentence");
      elsif Trimmed = "Backing file no longer exists"
        or else Trimmed = "Backing file no longer exists."
      then
         return Localization.Text ("ui.backing_file_missing_sentence");
      elsif Trimmed = "Backing file missing"
        or else Trimmed = "Backing file missing."
      then
         return Localization.Text ("ui.backing_file_missing_sentence");
      elsif Trimmed = "Save As required before saving this buffer"
        or else Trimmed = "Save As required before saving this buffer."
      then
         return Localization.Text ("ui.buffer_has_no_file_path_sentence");
      elsif Trimmed = "Parent directory is unavailable"
        or else Trimmed = "Parent directory is unavailable."
        or else Trimmed = "Parent directory unavailable"
        or else Trimmed = "Parent directory unavailable."
        or else Ada.Strings.Fixed.Index
          (Trimmed, "Parent directory does not exist:") = Trimmed'First
      then
         return Localization.Text ("ui.parent_directory_is_unavailable_sentence");
      elsif Trimmed = "File is not readable"
        or else Trimmed = "File is not readable."
      then
         return Localization.Text ("ui.file_is_not_readable_sentence");
      elsif Trimmed = "File is not writable"
        or else Trimmed = "File is not writable."
        or else Trimmed = "Replacement target is read-only"
        or else Trimmed = "Replacement target is read-only."
      then
         return Localization.Text ("ui.file_is_not_writable_sentence");
      elsif Trimmed = "Replacement target is not a regular file"
        or else Trimmed = "Replacement target is not a regular file."
      then
         return Localization.Text ("ui.target_is_not_a_file");
      elsif Trimmed = "Replacement target path is invalid"
        or else Trimmed = "Replacement target path is invalid."
        or else Trimmed = "Invalid project file path"
        or else Trimmed = "Invalid project file path."
      then
         return Localization.Text ("ui.invalid_file_path");
      elsif Trimmed = "Replacement text must be single-line"
        or else Trimmed = "Replacement text must be single-line."
      then
         return Localization.Text ("ui.replacement_text_must_be_single_line_sentence");
      elsif Trimmed = "Could not open file for replacement"
        or else Trimmed = "Could not open file for replacement."
      then
         return Localization.Text ("ui.could_not_open_file");
      elsif Trimmed = "Could not reload file"
        or else Trimmed = "Could not reload file."
        or else Trimmed = "Could not reload file; buffer unchanged"
        or else Trimmed = "Could not reload file; buffer unchanged."
        or else Trimmed = "Could not reload buffer"
        or else Trimmed = "Could not reload buffer."
      then
         return Localization.Text ("ui.could_not_reload_file_sentence");
      elsif Trimmed = "Could not save file"
        or else Trimmed = "Could not save file."
        or else Trimmed = "Could not write file; buffer remains dirty"
        or else Trimmed = "Could not write file; buffer remains dirty."
      then
         return Localization.Text ("ui.could_not_save_file_sentence");
      elsif Trimmed = "Rename blocked by unsaved changes"
        or else Trimmed = "Rename blocked by unsaved changes."
        or else Trimmed = "Delete blocked by unsaved changes"
        or else Trimmed = "Delete blocked by unsaved changes."
        or else Trimmed = "Dirty buffer file cannot be renamed"
        or else Trimmed = "Dirty buffer file cannot be renamed."
        or else Trimmed = "Dirty buffer file cannot be deleted"
        or else Trimmed = "Dirty buffer file cannot be deleted."
      then
         return Localization.Text ("ui.dirty_buffer_preserved");
      elsif Trimmed = "Unsaved changes require confirmation"
        or else Trimmed = "Unsaved changes require confirmation."
        or else Trimmed = "Dirty buffer cannot be closed"
        or else Trimmed = "Dirty buffer cannot be closed."
        or else Trimmed = "Cannot close project with unsaved changes"
        or else Trimmed = "Cannot close project with unsaved changes."
        or else Trimmed = "Cannot switch project with unsaved changes"
        or else Trimmed = "Cannot switch project with unsaved changes."
        or else Trimmed = "Cannot restore workspace with unsaved changes"
        or else Trimmed = "Cannot restore workspace with unsaved changes."
        or else Trimmed = "Save or resolve changes first"
        or else Trimmed = "Save or resolve changes first."
        or else Trimmed = "Project close blocked by unsaved changes"
        or else Trimmed = "Project close blocked by unsaved changes."
        or else Trimmed = "Project switch blocked by unsaved changes"
        or else Trimmed = "Project switch blocked by unsaved changes."
        or else Trimmed = "Workspace load blocked by unsaved changes"
        or else Trimmed = "Workspace load blocked by unsaved changes."
        or else Trimmed = "Dirty buffer file cannot be copied"
        or else Trimmed = "Dirty buffer file cannot be copied."
        or else Trimmed = "Dirty buffer file cannot be moved"
        or else Trimmed = "Dirty buffer file cannot be moved."
      then
         return Localization.Text ("ui.unsaved_changes_require_confirmation_sentence");
      elsif Trimmed = "No unsaved changes"
        or else Trimmed = "No unsaved changes."
      then
         return Localization.Text ("ui.no_unsaved_changes_sentence");
      elsif Trimmed = "File conflict requires resolution"
        or else Trimmed = "File conflict requires resolution."
        or else Trimmed = "File conflict requires resolution before save-and-close"
        or else Trimmed = "File conflict requires resolution before save-and-close."
        or else Trimmed = "File changed on disk; choose how to proceed"
        or else Trimmed = "File changed on disk; choose how to proceed."
        or else Trimmed = "File conflict detected; choose how to proceed"
        or else Trimmed = "File conflict detected; choose how to proceed."
      then
         return Localization.Text ("ui.file_conflict_requires_resolution_sentence");
      elsif Trimmed = "Reload will discard unsaved changes"
        or else Trimmed = "Reload will discard unsaved changes."
        or else Trimmed = "Reload will discard unsaved changes. Disk version has changed since file was opened."
        or else Trimmed = "Reload will discard unsaved changes, but the backing file is missing."
        or else Trimmed = "Reload will discard unsaved changes. Backing file was replaced."
      then
         return Localization.Text ("ui.reload_will_discard_unsaved_changes_sentence");
      elsif Trimmed = "Kept buffer changes; file remains conflicted"
        or else Trimmed = "Kept buffer changes; file remains conflicted."
      then
         return Localization.Text ("ui.kept_buffer_changes_file_remains_conflicted_sentence");
      elsif Trimmed = "File conflict cancelled"
        or else Trimmed = "File conflict cancelled."
        or else Trimmed = "File conflict canceled"
        or else Trimmed = "File conflict canceled."
      then
         return Localization.Text ("ui.file_conflict_cancelled_sentence");
      elsif Trimmed = "No changes to overwrite"
        or else Trimmed = "No changes to overwrite."
      then
         return Localization.Text ("ui.no_changes_to_overwrite_sentence");
      elsif Trimmed = "No previous navigation location"
        or else Trimmed = "No previous navigation location."
      then
         return Localization.Text ("ui.no_previous_navigation_location_sentence");
      elsif Trimmed = "Navigation: no previous navigation location"
        or else Trimmed = "Navigation: No previous navigation location"
        or else Trimmed = "Navigation: No previous navigation location."
      then
         return Localization.Text ("ui.navigation_no_previous_navigation_location_sentence");
      elsif Trimmed = "No next navigation location"
        or else Trimmed = "No next navigation location."
      then
         return Localization.Text ("ui.no_next_navigation_location_sentence");
      elsif Trimmed = "Navigation: no next navigation location"
        or else Trimmed = "Navigation: No next navigation location"
        or else Trimmed = "Navigation: No next navigation location."
      then
         return Localization.Text ("ui.navigation_no_next_navigation_location_sentence");
      elsif Trimmed = "No navigation history"
        or else Trimmed = "No navigation history."
        or else Trimmed = "No navigation history to clear"
        or else Trimmed = "No navigation history to clear."
      then
         return Localization.Text ("ui.no_navigation_history_sentence");
      elsif Trimmed = "Navigation: no navigation history"
        or else Trimmed = "Navigation: No navigation history"
        or else Trimmed = "Navigation: No navigation history."
        or else Trimmed = "Navigation: no navigation history to clear"
        or else Trimmed = "Navigation: No navigation history to clear"
        or else Trimmed = "Navigation: No navigation history to clear."
      then
         return Localization.Text ("ui.navigation_no_navigation_history_sentence");
      elsif Trimmed = "Navigation target unavailable"
        or else Trimmed = "Navigation target unavailable."
      then
         return Localization.Text ("ui.target_no_longer_exists_sentence");
      elsif Trimmed = "Navigation: navigation target unavailable"
        or else Trimmed = "Navigation: Navigation target unavailable"
        or else Trimmed = "Navigation: Navigation target unavailable."
        or else Trimmed = "Navigation: target no longer exists"
        or else Trimmed = "Navigation: Target no longer exists"
        or else Trimmed = "Navigation: Target no longer exists."
      then
         return Localization.Text ("ui.navigation_target_no_longer_exists_sentence");
      elsif Trimmed = "No clean buffers"
        or else Trimmed = "No clean buffers."
      then
         return Localization.Text ("ui.no_clean_buffers_sentence");
      elsif Trimmed = "No dirty file-backed buffers"
        or else Trimmed = "No dirty file-backed buffers."
      then
         return Localization.Text ("ui.no_dirty_file_backed_buffers_sentence");
      elsif Trimmed = "Close cancelled"
        or else Trimmed = "Close cancelled."
        or else Trimmed = "Close canceled"
        or else Trimmed = "Close canceled."
      then
         return Localization.Text ("ui.close_cancelled_sentence");
      elsif Trimmed = "Save failed; buffer remains open"
        or else Trimmed = "Save failed; buffer remains open."
        or else Trimmed = "Save failed; buffer remains open and dirty"
        or else Trimmed = "Save failed; buffer remains open and dirty."
        or else Trimmed = "Save failed; project close cancelled"
        or else Trimmed = "Save failed; project close cancelled."
      then
         return Localization.Text ("ui.save_failed_buffer_remains_open_sentence");
      elsif Trimmed = "Save As required before saving this buffer"
        or else Trimmed = "Save As required before saving this buffer."
      then
         return Localization.Text ("ui.save_as_required_before_saving_this_buffer");
      elsif Trimmed = "Buffer has no file path"
        or else Trimmed = "Buffer has no file path."
      then
         return Localization.Text ("ui.buffer_has_no_file_path_sentence");
      elsif Trimmed = "Command unavailable while confirmation is pending"
        or else Trimmed = "Command unavailable while confirmation is pending."
      then
         return Localization.Text ("ui.command_unavailable_while_confirmation_is_pending_sentence");
      elsif Trimmed = "Another prompt is active"
        or else Trimmed = "Another prompt is active."
      then
         return Localization.Text ("ui.another_prompt_is_active_sentence");
      elsif Trimmed = "Prompt cancelled"
        or else Trimmed = "Prompt cancelled."
        or else Trimmed = "Prompt canceled"
        or else Trimmed = "Prompt canceled."
      then
         return Localization.Text ("ui.prompt_cancelled_sentence");
      elsif Trimmed = "Conflict prompt is stale"
        or else Trimmed = "Conflict prompt is stale."
        or else Trimmed = "Prompt is stale"
        or else Trimmed = "Prompt is stale."
      then
         return Localization.Text ("ui.prompt_is_stale_sentence");
      elsif Trimmed = "No pending confirmation"
        or else Trimmed = "No pending confirmation."
        or else Trimmed = "No close confirmation pending"
        or else Trimmed = "No close confirmation pending."
        or else Trimmed = "No pending dirty-prune apply confirmation"
        or else Trimmed = "No pending dirty-prune apply confirmation."
        or else Trimmed = "No pending reset-all confirmation"
        or else Trimmed = "No pending reset-all confirmation."
      then
         return Localization.Text ("ui.no_pending_confirmation_sentence");
      elsif Trimmed = "Reload/revert requires its own explicit confirmation"
        or else Trimmed = "Reload/revert requires its own explicit confirmation."
      then
         return Localization.Text ("ui.reload_or_revert_requires_confirmation");
      elsif Trimmed = "Reset requires confirmation"
        or else Trimmed = "Reset requires confirmation."
      then
         return Localization.Text ("ui.reset_requires_confirmation_sentence");
      elsif Trimmed = "Pending transition cancelled"
        or else Trimmed = "Pending transition cancelled."
        or else Trimmed = "Pending transition canceled"
        or else Trimmed = "Pending transition canceled."
      then
         return Localization.Text ("ui.pending_transition_cancelled_sentence");
      elsif Trimmed = "Switch project cancelled"
        or else Trimmed = "Switch project cancelled."
        or else Trimmed = "Switch project canceled"
        or else Trimmed = "Switch project canceled."
      then
         return Localization.Text ("ui.switch_project_cancelled_sentence");
      elsif Trimmed = "Close project cancelled"
        or else Trimmed = "Close project cancelled."
        or else Trimmed = "Close project canceled"
        or else Trimmed = "Close project canceled."
      then
         return Localization.Text ("ui.close_project_cancelled_sentence");
      elsif Trimmed = "Project open cancelled"
        or else Trimmed = "Project open cancelled."
        or else Trimmed = "Project open canceled"
        or else Trimmed = "Project open canceled."
      then
         return Localization.Text ("ui.project_open_cancelled_sentence");
      elsif Trimmed = "Reload cancelled"
        or else Trimmed = "Reload cancelled."
        or else Trimmed = "Reload canceled"
        or else Trimmed = "Reload canceled."
      then
         return Localization.Text ("ui.reload_cancelled_sentence");
      elsif Trimmed = "Revert cancelled"
        or else Trimmed = "Revert cancelled."
        or else Trimmed = "Revert canceled"
        or else Trimmed = "Revert canceled."
      then
         return Localization.Text ("ui.revert_cancelled_sentence");
      elsif Trimmed = "No build candidates found"
        or else Trimmed = "No build candidates found."
        or else Trimmed = "No build candidates"
        or else Trimmed = "No build candidates."
      then
         return Localization.Text ("ui.no_build_candidates_sentence");
      elsif Trimmed = "No build tool selected"
        or else Trimmed = "No build tool selected."
        or else Trimmed = "Build run unavailable: choose a build tool first"
        or else Trimmed = "Build run unavailable: choose a build tool first."
        or else Trimmed = "Build unavailable: build tool required"
        or else Trimmed = "Build unavailable: build tool required."
      then
         return Localization.Text ("ui.no_build_tool_selected_sentence");
      elsif Trimmed = "No build candidate selected"
        or else Trimmed = "No build candidate selected."
        or else Trimmed = "No build candidate selected after working context change"
        or else Trimmed = "No build candidate selected after working context change."
        or else Trimmed = "No build candidate selected after manual argv edit"
        or else Trimmed = "No build candidate selected after manual argv edit."
        or else Trimmed = "Build run unavailable: no build candidate selected"
        or else Trimmed = "Build run unavailable: no build candidate selected."
      then
         return Localization.Text ("ui.no_build_candidate_selected_sentence");
      elsif Trimmed = "Build run unavailable: review the request and acknowledge consent first"
        or else Trimmed = "Build run unavailable: review the request and acknowledge consent first."
        or else Trimmed = "Build unavailable: consent required"
        or else Trimmed = "Build unavailable: consent required."
        or else Trimmed = "Consent required"
        or else Trimmed = "Consent required."
        or else Trimmed = "Consent missing: review and acknowledge the build request"
        or else Trimmed = "Consent missing: review and acknowledge the build request."
        or else Trimmed = "Build candidate applied to transient request; Consent missing: review and acknowledge the build request"
        or else Trimmed = "Build candidate applied to transient request; Consent missing: review and acknowledge the build request."
      then
         return Localization.Text ("ui.build_consent_required");
      elsif Trimmed = "Consent stale"
        or else Trimmed = "Consent stale."
        or else Trimmed = "Consent stale: review the changed build request"
        or else Trimmed = "Consent stale: review the changed build request."
        or else Trimmed = "Build run unavailable: consent is stale after the request changed"
        or else Trimmed = "Build run unavailable: consent is stale after the request changed."
      then
         return Localization.Text ("ui.build_consent_is_stale");
      elsif Trimmed = "Build candidate file no longer exists"
        or else Trimmed = "Build candidate file no longer exists."
        or else Trimmed = "Build run unavailable: selected project working context is unavailable"
        or else Trimmed = "Build run unavailable: selected project working context is unavailable."
        or else Trimmed = "candidate unavailable: source project context is unavailable"
        or else Trimmed = "candidate unavailable: source project context is unavailable."
        or else Trimmed = "Project root unavailable"
        or else Trimmed = "Project root unavailable."
        or else Trimmed = "Build working directory is unavailable"
        or else Trimmed = "Build working directory is unavailable."
      then
         return Localization.Text ("ui.target_no_longer_exists_sentence");
      elsif Trimmed = "Build run unavailable: working context must come from the current project/workspace"
        or else Trimmed = "Build run unavailable: working context must come from the current project/workspace."
        or else Trimmed = "Build working context canonical path required"
        or else Trimmed = "Build working context canonical path required."
      then
         return Localization.Text ("ui.target_is_outside_the_current_project_sentence");
      elsif Trimmed = "Build run unavailable: no project working context selected"
        or else Trimmed = "Build run unavailable: no project working context selected."
        or else Trimmed = "Build working directory is required"
        or else Trimmed = "Build working directory is required."
        or else Trimmed = "Build working context required"
        or else Trimmed = "Build working context required."
        or else Trimmed = "No canonical project/workspace context"
        or else Trimmed = "No canonical project/workspace context."
      then
         return Localization.Text ("ui.no_project_open_sentence");
      elsif Trimmed = "Build execution is unavailable"
        or else Trimmed = "Build execution is unavailable."
        or else Trimmed = "Build execution backend is disabled"
        or else Trimmed = "Build execution backend is disabled."
        or else Trimmed = "Build run unavailable: execution backend is disabled"
        or else Trimmed = "Build run unavailable: execution backend is disabled."
        or else Trimmed = "Build unavailable: execution backend disabled"
        or else Trimmed = "Build unavailable: execution backend disabled."
        or else Trimmed = "Build unavailable: cancellation unsupported"
        or else Trimmed = "Build unavailable: cancellation unsupported."
      then
         return Localization.Text ("ui.build_execution_is_unavailable_sentence");
      elsif Trimmed = "No build request"
        or else Trimmed = "No build request."
        or else Trimmed = "No build request ready"
        or else Trimmed = "No build request ready."
        or else Trimmed = "Build request is invalid"
        or else Trimmed = "Build request is invalid."
        or else Trimmed = "Build request is not ready"
        or else Trimmed = "Build request is not ready."
        or else Trimmed = "candidate request could not be formed"
        or else Trimmed = "candidate request could not be formed."
        or else Trimmed = "candidate request is not structured argv"
        or else Trimmed = "candidate request is not structured argv."
        or else Trimmed = "Build request is not ready for consent"
        or else Trimmed = "Build request is not ready for consent."
        or else Trimmed = "Build unavailable: structured arguments invalid"
        or else Trimmed = "Build unavailable: structured arguments invalid."
        or else Trimmed = "Build run unavailable: arguments must be structured tokens, not shell text"
        or else Trimmed = "Build run unavailable: arguments must be structured tokens, not shell text."
        or else Trimmed = "Build run unavailable: custom shell commands are not supported"
        or else Trimmed = "Build run unavailable: custom shell commands are not supported."
        or else Trimmed = "Build run unavailable: request option is not supported for the selected candidate"
        or else Trimmed = "Build run unavailable: request option is not supported for the selected candidate."
      then
         return Localization.Text ("ui.no_build_request_ready_sentence");
      elsif Trimmed = "No build output captured"
        or else Trimmed = "No build output captured."
        or else Trimmed = "No build output"
        or else Trimmed = "No build output."
        or else Trimmed = "Build output unavailable"
        or else Trimmed = "Build output unavailable."
        or else Trimmed = "Output unavailable"
        or else Trimmed = "Output unavailable."
        or else Trimmed = "output unavailable"
        or else Trimmed = "output unavailable."
      then
         return Localization.Text ("ui.no_build_output_captured_sentence");
      elsif Trimmed = "No stdout captured"
        or else Trimmed = "No stdout captured."
        or else Trimmed = "No standard output captured"
        or else Trimmed = "No standard output captured."
      then
         return Localization.Text ("ui.no_stdout_captured_sentence");
      elsif Trimmed = "No stderr captured"
        or else Trimmed = "No stderr captured."
        or else Trimmed = "No standard error captured"
        or else Trimmed = "No standard error captured."
      then
         return Localization.Text ("ui.no_stderr_captured_sentence");
      elsif Trimmed = "Item could not be renamed"
        or else Trimmed = "Item could not be renamed."
      then
         return Localization.Text ("ui.file_or_directory_could_not_be_renamed");
      elsif Trimmed = "File renamed"
        or else Trimmed = "File renamed."
      then
         return Localization.Text ("ui.file_renamed_sentence");
      elsif Trimmed = "Directory renamed"
        or else Trimmed = "Directory renamed."
      then
         return Localization.Text ("ui.directory_renamed_sentence");
      elsif Trimmed = "File deleted"
        or else Trimmed = "File deleted."
      then
         return Localization.Text ("ui.file_deleted_sentence");
      elsif Trimmed = "Directory deleted"
        or else Trimmed = "Directory deleted."
      then
         return Localization.Text ("ui.directory_deleted_sentence");
      elsif Trimmed = "Create file cancelled"
        or else Trimmed = "Create file cancelled."
      then
         return Localization.Text ("ui.create_file_cancelled_sentence");
      elsif Trimmed = "Create directory cancelled"
        or else Trimmed = "Create directory cancelled."
      then
         return Localization.Text ("ui.create_directory_cancelled_sentence");
      elsif Trimmed = "Rename cancelled"
        or else Trimmed = "Rename cancelled."
      then
         return Localization.Text ("ui.rename_cancelled_sentence");
      elsif Trimmed = "Delete cancelled"
        or else Trimmed = "Delete cancelled."
      then
         return Localization.Text ("ui.delete_cancelled_sentence");
      elsif Trimmed = "File created; refresh failed"
        or else Trimmed = "File created; refresh failed."
      then
         return Localization.Text ("ui.file_created_refresh_failed_sentence");
      elsif Trimmed = "Directory created; refresh failed"
        or else Trimmed = "Directory created; refresh failed."
      then
         return Localization.Text ("ui.directory_created_refresh_failed_sentence");

      elsif Trimmed = "Workspace state restored"
        or else Trimmed = "Workspace state restored."
        or else Trimmed = "Workspace restored"
        or else Trimmed = "Workspace restored."
      then
         return Localization.Text ("ui.workspace_restored_sentence");
      elsif Trimmed = "No workspace restored"
        or else Trimmed = "No workspace restored."
        or else Trimmed = "No workspace session restored"
        or else Trimmed = "No workspace session restored."
        or else Trimmed = "Workspace session malformed; no session restored"
        or else Trimmed = "Workspace session malformed; no session restored."
        or else Trimmed = "Workspace session unreadable; no session restored"
        or else Trimmed = "Workspace session unreadable; no session restored."
      then
         return Localization.Text ("ui.no_workspace_restored_sentence");
      elsif Trimmed = "Workspace state is invalid"
        or else Trimmed = "Workspace state is invalid."
        or else Trimmed = "Workspace state version is unsupported"
        or else Trimmed = "Workspace state version is unsupported."
        or else Trimmed = "Load workspace state failed"
        or else Trimmed = "Load workspace state failed."
        or else Trimmed = "Workspace could not be restored"
        or else Trimmed = "Workspace could not be restored."
      then
         return Localization.Text ("ui.workspace_could_not_be_restored_sentence");
      elsif Trimmed = "Workspace state available"
        or else Trimmed = "Workspace state available."
        or else Trimmed = "Workspace available"
        or else Trimmed = "Workspace available."
        or else Trimmed = "Workspace available. Run Restore Workspace."
        or else Trimmed = "Workspace available. Run Restore Workspace State."
      then
         return Localization.Text ("ui.workspace_available_run_restore_workspace");
      elsif Trimmed = "Workspace state cleared"
        or else Trimmed = "Workspace state cleared."
        or else Trimmed = "Workspace cleared"
        or else Trimmed = "Workspace cleared."
      then
         return Localization.Text ("ui.workspace_cleared_sentence");
      elsif Trimmed = "Clear workspace state failed"
        or else Trimmed = "Clear workspace state failed."
        or else Trimmed = "Workspace could not be cleared"
        or else Trimmed = "Workspace could not be cleared."
      then
         return Localization.Text ("ui.workspace_could_not_be_cleared_sentence");
      elsif Trimmed = "Workspace state partially restored"
        or else Trimmed = "Workspace state partially restored."
        or else Trimmed = "Workspace restored with missing files skipped"
        or else Trimmed = "Workspace restored with missing files skipped."
        or else Trimmed = "Workspace loaded with stale entries ignored"
        or else Trimmed = "Workspace loaded with stale entries ignored."
        or else Trimmed = "Workspace loaded with stale or unsupported structural entries ignored"
        or else Trimmed = "Workspace loaded with stale or unsupported structural entries ignored."
      then
         return Localization.Text ("ui.workspace_restored_with_missing_entries_skipped");
      elsif Trimmed = "No recent projects"
        or else Trimmed = "No recent projects."
        or else Trimmed = "Recent Projects list empty"
        or else Trimmed = "Recent Projects list empty."
      then
         return Localization.Text ("ui.no_recent_projects_sentence");
      elsif Trimmed = "Recent project is unavailable"
        or else Trimmed = "Recent project is unavailable."
        or else Trimmed = "Project path no longer exists"
        or else Trimmed = "Project path no longer exists."
        or else Trimmed = "Recent project path no longer exists"
        or else Trimmed = "Recent project path no longer exists."
      then
         return Localization.Text ("ui.target_no_longer_exists_sentence");
      elsif Trimmed = "Recent Projects loaded with invalid entries ignored"
        or else Trimmed = "Recent Projects loaded with invalid entries ignored."
        or else Trimmed = "Recent Projects loaded with invalid lightweight entries ignored"
        or else Trimmed = "Recent Projects loaded with invalid lightweight entries ignored."
      then
         return Localization.Text ("ui.recent_projects_loaded_with_invalid_entries_ignored_sentence");
      elsif Trimmed = "Editor ready"
        or else Trimmed = "Editor ready."
      then
         return Localization.Text ("ui.workflow_messages.ready");
      elsif Trimmed = "Editor ready with configuration warnings"
        or else Trimmed = "Editor ready with configuration warnings."
      then
         return Localization.Text ("ui.ready_with_configuration_warnings");
      elsif Trimmed = "Editor ready with workspace project unavailable"
        or else Trimmed = "Editor ready with workspace project unavailable."
      then
         return Localization.Text ("ui.ready_with_workspace_project_unavailable");
      elsif Trimmed = "Settings file malformed; using defaults"
        or else Trimmed = "Settings file malformed; using defaults."
        or else Trimmed = "Settings file has an invalid format"
        or else Trimmed = "Settings file has an invalid format."
        or else Trimmed = "Settings file is invalid"
        or else Trimmed = "Settings file is invalid."
      then
         return Localization.Text ("ui.settings_file_is_invalid_sentence");
      elsif Trimmed = "Settings loaded with invalid values reset to defaults"
        or else Trimmed = "Settings loaded with invalid values reset to defaults."
        or else Trimmed = "Settings loaded with ignored invalid entries"
        or else Trimmed = "Settings loaded with ignored invalid entries."
      then
         return Localization.Text ("ui.settings_loaded_with_invalid_values_reset_to_defaults_sentence");
      elsif Trimmed = "Settings file unavailable"
        or else Trimmed = "Settings file unavailable."
      then
         return Localization.Text ("ui.settings_file_unavailable_sentence");
      elsif Trimmed = "Settings reset to defaults"
        or else Trimmed = "Settings reset to defaults."
      then
         return Localization.Text ("ui.settings_reset_to_defaults_sentence");
      elsif Trimmed = "No setting selected"
        or else Trimmed = "No setting selected."
      then
         return Localization.Text ("ui.no_setting_selected_sentence");
      elsif Trimmed = "Selected setting is not editable"
        or else Trimmed = "Selected setting is not editable."
      then
         return Localization.Text ("ui.selected_setting_is_not_editable_sentence");
      elsif Trimmed = "Selected setting is not toggleable"
        or else Trimmed = "Selected setting is not toggleable."
      then
         return Localization.Text ("ui.selected_setting_is_not_toggleable_sentence");
      elsif Trimmed = "Selected setting is already default"
        or else Trimmed = "Selected setting is already default."
        or else Trimmed = "Setting is already default"
        or else Trimmed = "Setting is already default."
      then
         return Localization.Text ("ui.selected_setting_is_already_default_sentence");
      elsif Trimmed = "Invalid setting value"
        or else Trimmed = "Invalid setting value."
        or else Trimmed = "Setting value is invalid"
        or else Trimmed = "Setting value is invalid."
      then
         return Localization.Text ("ui.invalid_setting_value_sentence");
      elsif Trimmed = "Keybindings file malformed; default keybindings active"
        or else Trimmed = "Keybindings file malformed; default keybindings active."
        or else Trimmed = "Keybindings file has an invalid format"
        or else Trimmed = "Keybindings file has an invalid format."
      then
         return Localization.Text ("ui.default_keybindings_active");
      elsif Trimmed = "Keybindings loaded with rejected invalid bindings"
        or else Trimmed = "Keybindings loaded with rejected invalid bindings."
        or else Trimmed = "Keybindings loaded with ignored invalid entries"
        or else Trimmed = "Keybindings loaded with ignored invalid entries."
      then
         return Localization.Text ("ui.keybindings_loaded_with_rejected_bindings");
      elsif Trimmed = "Keybinding entry is malformed"
        or else Trimmed = "Keybinding entry is malformed."
        or else Trimmed = "Invalid shortcut"
        or else Trimmed = "Invalid shortcut."
        or else Trimmed = "Shortcut is invalid"
        or else Trimmed = "Shortcut is invalid."
      then
         return Localization.Text ("ui.shortcut_is_invalid_sentence");
      elsif Trimmed = "Shortcut is already assigned"
        or else Trimmed = "Shortcut is already assigned."
        or else Trimmed = "Keybinding conflict: shortcut already assigned"
        or else Trimmed = "Keybinding conflict: shortcut already assigned."
      then
         return Localization.Text ("ui.shortcut_is_already_assigned_sentence");
      elsif Trimmed = "Command is not bindable"
        or else Trimmed = "Command is not bindable."
        or else Trimmed = "Selected command is not bindable"
        or else Trimmed = "Selected command is not bindable."
      then
         return Localization.Text ("ui.selected_command_is_not_bindable_sentence");
      elsif Trimmed = "No command selected"
        or else Trimmed = "No command selected."
      then
         return Localization.Text ("ui.no_command_selected_sentence");
      elsif Trimmed = "No keybinding selected"
        or else Trimmed = "No keybinding selected."
      then
         return Localization.Text ("ui.no_keybinding_selected_sentence");
      elsif Trimmed = "Keybinding assignment cancelled"
        or else Trimmed = "Keybinding assignment cancelled."
        or else Trimmed = "Keybinding assignment canceled"
        or else Trimmed = "Keybinding assignment canceled."
      then
         return Localization.Text ("ui.keybinding_assignment_cancelled_sentence");
      elsif Trimmed = "Keybindings reset to defaults"
        or else Trimmed = "Keybindings reset to defaults."
      then
         return Localization.Text ("ui.keybindings_reset_to_defaults_sentence");
      elsif Trimmed = "No configuration audit results"
        or else Trimmed = "No configuration audit results."
      then
         return Localization.Text ("ui.no_configuration_audit_results_sentence");
      elsif Trimmed = "All configuration domains reset after explicit confirmation"
        or else Trimmed = "All configuration domains reset after explicit confirmation."
      then
         return Localization.Text ("ui.all_configuration_domains_reset");
      elsif Trimmed = "Reset all configuration requested. Run configuration.reset-all.confirm to confirm or configuration.reset-all.cancel to cancel; project files and dirty buffers will not be changed"
        or else Trimmed = "Reset all configuration requested. Run configuration.reset-all.confirm to confirm or configuration.reset-all.cancel to cancel; project files and dirty buffers will not be changed."
      then
         return Localization.Text ("ui.reset_all_configuration_requires_confirmation");
      elsif Trimmed = "Command Palette closed"
        or else Trimmed = "Command Palette closed."
        or else Trimmed = "Command Palette is closed"
        or else Trimmed = "Command Palette is closed."
      then
         return Localization.Text ("ui.command_palette_closed_sentence");
      elsif Trimmed = "No commands"
        or else Trimmed = "No commands."
      then
         return Localization.Text ("ui.no_commands_sentence");
      elsif Trimmed = "No available commands"
        or else Trimmed = "No available commands."
      then
         return Localization.Text ("ui.no_available_commands_sentence");
      elsif Ada.Strings.Fixed.Index
          (Trimmed, "No available commands match") = Trimmed'First
      then
         return Localization.Text ("ui.no_matching_available_commands");
      elsif Ada.Strings.Fixed.Index
          (Trimmed, "No commands match") = Trimmed'First
      then
         return Localization.Text ("ui.no_matching_commands_sentence");
      elsif Trimmed = "No bookmarks"
        or else Trimmed = "No bookmarks."
      then
         return Localization.Text ("ui.no_bookmarks_sentence");
      elsif Trimmed = "No bookmarkable location"
        or else Trimmed = "No bookmarkable location."
      then
         return Localization.Text ("ui.no_bookmarkable_location_sentence");
      elsif Trimmed = "No bookmark in active file"
        or else Trimmed = "No bookmark in active file."
      then
         return Localization.Text ("ui.no_bookmark_in_active_file_sentence");
      elsif Trimmed = "Bookmark target unavailable"
        or else Trimmed = "Bookmark target unavailable."
        or else Trimmed = "Bookmark target no longer exists"
        or else Trimmed = "Bookmark target no longer exists."
      then
         return Localization.Text ("ui.target_no_longer_exists_sentence");
      elsif Trimmed = "Outline shown"
        or else Trimmed = "Outline shown."
      then
         return Localization.Text ("ui.outline_shown_sentence");
      elsif Trimmed = "Outline focused"
        or else Trimmed = "Outline focused."
      then
         return Localization.Text ("ui.outline_focused_sentence");
      elsif Trimmed = "Build UI shown"
        or else Trimmed = "Build UI shown."
      then
         return Localization.Text ("ui.build_output_shown");
      elsif Trimmed = "Build UI focused"
        or else Trimmed = "Build UI focused."
      then
         return Localization.Text ("ui.build_output_focused");
      elsif Trimmed = "Build UI hidden"
        or else Trimmed = "Build UI hidden."
      then
         return Localization.Text ("ui.build_output_hidden");
      elsif Trimmed = "Build UI toggled"
        or else Trimmed = "Build UI toggled."
      then
         return Localization.Text ("ui.build_output_toggled");
      elsif Trimmed = "Build panel is closed; open Build before running build.run"
        or else Trimmed = "Build panel is closed; open Build before running build.run."
      then
         return Localization.Text ("ui.build_output_is_closed_open_build_output_before_running");
      elsif Trimmed = "Diagnostics shown"
        or else Trimmed = "Diagnostics shown."
      then
         return Localization.Text ("ui.diagnostics_shown_sentence");
      elsif Trimmed = "Diagnostics cleared"
        or else Trimmed = "Diagnostics cleared."
      then
         return Localization.Text ("ui.diagnostics_cleared_sentence");
      elsif Trimmed = "Diagnostics updated"
        or else Trimmed = "Diagnostics updated."
      then
         return Localization.Text ("ui.diagnostics_updated_sentence");
      elsif Trimmed = "No diagnostics produced"
        or else Trimmed = "No diagnostics produced."
        or else Trimmed = "No diagnostics to reveal yet"
        or else Trimmed = "No diagnostics to reveal yet."
      then
         return Localization.Text ("ui.no_diagnostics_sentence");
      elsif Trimmed = "No diagnostics"
        or else Trimmed = "No diagnostics."
        or else Trimmed = "Diagnostics: none"
      then
         return Localization.Text ("ui.no_diagnostics_sentence");
      elsif Trimmed = "No source target"
        or else Trimmed = "No source target."
        or else Trimmed = "Selected diagnostic has no source target"
        or else Trimmed = "Selected diagnostic has no source target."
      then
         return Localization.Text ("ui.selected_diagnostic_has_no_source_target_sentence");
      else
         return Text;
      end if;
   end Normalize_Workflow_Message;

end Editor.Commands.Workflow_Messages;
