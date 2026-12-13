with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Localization;
package Editor.Commands.Workflow_Messages is

   function Reason_Target_Stale return String is
     (Editor.Localization.Text ("ui.workflow_messages.target_stale"));
   function Reason_Target_Missing return String is
     (Editor.Localization.Text ("ui.target_no_longer_exists_sentence"));
   function Reason_Close_Review_Stale return String is
     (Editor.Localization.Text ("ui.workflow_messages.close_review_stale"));
   function Reason_Project_Search_Result_Stale return String is
     (Editor.Localization.Text ("ui.search_result_is_stale_run_project_search_again"));
   function Reason_Search_Result_Stale_Rerun return String is
     (Editor.Localization.Text ("ui.search_result_is_stale_rerun_search_sentence"));
   function Reason_Replacement_Preview_Stale return String is
     (Editor.Localization.Text ("ui.workflow_messages.replacement_preview_stale"));
   function Reason_Replacement_Preview_Stale_Rerun return String is
     (Editor.Localization.Text ("ui.replacement_preview_is_stale_rerun_search"));
   function Reason_Selected_Replacement_Stale return String is
     (Editor.Localization.Text ("ui.selected_replacement_is_stale"));
   function Reason_Diagnostic_Edit_Stale_Target return String is
     (Editor.Localization.Text ("ui.workflow_messages.diagnostic_edit_stale_target"));
   function Reason_File_Tree_Item_Stale return String is
     (Editor.Localization.Text ("ui.workflow_messages.file_tree_item_stale"));
   function Reason_Target_Line_Unavailable return String is
     (Editor.Localization.Text ("ui.target_line_is_unavailable_sentence"));
   function Reason_Diagnostic_Target_Line_Unavailable return String is
     (Editor.Localization.Text ("ui.diagnostic_target_line_is_unavailable_sentence"));
   function Reason_Diagnostic_Target_Line_Outside_Buffer return String is
     (Editor.Localization.Text ("ui.workflow_messages.diagnostic_target_line_outside_buffer"));
   function Reason_Diagnostic_Target_Column_Unavailable return String is
     (Editor.Localization.Text ("ui.workflow_messages.diagnostic_target_column_unavailable"));
   function Reason_Diagnostic_Target_Column_Outside_Line return String is
     (Editor.Localization.Text ("ui.diagnostic_target_column_is_outside_the_line"));

   function Normalize_Workflow_Message
     (Text : String) return String;

end Editor.Commands.Workflow_Messages;
