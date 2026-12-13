with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Availability_Metadata;
with Editor.Commands.Payloads;
with Ada.Containers;

with Text_Buffer;

with Editor.Buffers;
with Editor.Clipboard;
with Editor.Command_Execution;
with Editor.Executor;
with Editor.Executor.Line_Edit_Commands;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.Clipboard;
with Editor.Executor.Edits;
with Editor.Executor.History;
with Editor.History;
with Editor.Messages;
with Editor.Render_Cache;
with Editor.Selection;
with Editor.Localization;

package body Editor.Executor.Editing_Commands is

   use type Ada.Containers.Count_Type;
   use type Editor.Command_Ids.Command_Id;
   use type Editor.Messages.Message_Severity;
   use type Editor.Selection.Selection_Validation_Status;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   procedure Report_Success
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Success;

   procedure Report_Error
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Error;

   procedure Report_Editing_Status
     (S      : in out Editor.State.State_Type;
      Id     : Editor.Command_Ids.Command_Id;
      Status : Editor.Executor.Edits.Line_Edit_Status)
   is
   begin
      case Status is
         when Editor.Executor.Edits.Selection_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_selection"));
         when Editor.Executor.Edits.Nothing_Selected =>
            Report_Info (S, Localization.Text ("ui.nothing_selected"));
         when Editor.Executor.Edits.Invalid_Selection =>
            Report_Error (S, Localization.Text ("ui.invalid_selection"));
         when Editor.Executor.Edits.Selection_Delete_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_selection"));
         when Editor.Executor.Edits.No_Active_Buffer =>
            Report_Info (S, Localization.Text ("ui.no_active_buffer_sentence"));
         when Editor.Executor.Edits.No_Caret_Location =>
            Report_Info (S, Localization.Text ("ui.no_caret_location"));
         when Editor.Executor.Edits.Nothing_To_Trim =>
            Report_Info (S, Localization.Text ("ui.nothing_to_trim"));
         when Editor.Executor.Edits.Trailing_Whitespace_Trimmed =>
            Report_Success (S, Localization.Text ("ui.trimmed_trailing_whitespace"));
         when Editor.Executor.Edits.Trim_Trailing_Whitespace_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_trim_trailing_whitespace"));
         when Editor.Executor.Edits.Nothing_To_Delete =>
            Report_Info (S, Localization.Text ("ui.nothing_to_delete"));
         when Editor.Executor.Edits.Previous_Character_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_previous_character"));
         when Editor.Executor.Edits.Next_Character_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_next_character"));
         when Editor.Executor.Edits.Delete_Previous_Character_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_previous_character"));
         when Editor.Executor.Edits.Delete_Next_Character_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_next_character"));
         when Editor.Executor.Edits.Previous_Word_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_previous_word"));
         when Editor.Executor.Edits.Next_Word_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_next_word"));
         when Editor.Executor.Edits.Delete_Previous_Word_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_previous_word"));
         when Editor.Executor.Edits.Delete_Next_Word_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_next_word"));
         when others =>
            Report_Error (S, Localization.Text ("ui.could_not_edit_text"));
      end case;
   end Report_Editing_Status;

   function Has_Buffer (S : Editor.State.State_Type) return Boolean is
   begin
      return Editor.State.Has_Active_Buffer (S);
   end Has_Buffer;

   function Is_Trailing_Whitespace_Character
     (Ch : Character) return Boolean
   is
   begin
      return Ch = ' ' or else Ch = ASCII.HT;
   end Is_Trailing_Whitespace_Character;

   function Row_For_Buffer_Index
     (S     : Editor.State.State_Type;
      Index : Editor.Cursors.Cursor_Index) return Natural
   is
      Limit : constant Natural :=
        Natural'Min (Natural (Index), Text_Buffer.Length (S.Buffer));
      Row   : Natural := 0;
   begin
      if Limit = 0 then
         return 0;
      end if;

      for Pos in 0 .. Limit - 1 loop
         if Text_Buffer.Character_At (S.Buffer, Pos) = ASCII.LF then
            Row := Row + 1;
         end if;
      end loop;

      return Row;
   end Row_For_Buffer_Index;

   function Trim_Trailing_Whitespace_Would_Change
     (S : Editor.State.State_Type) return Boolean
   is
      Len              : constant Natural := Text_Buffer.Length (S.Buffer);
      Line_Start       : Natural := 0;
      I                : Natural := 0;
      Line_End         : Natural := 0;
      Row              : Natural := 0;
      Selection_Range  : Editor.Selection.Active_Selection_Range;
      Selection_Status : Editor.Selection.Selection_Validation_Status;
      First_Row        : Natural := 0;
      Last_Row         : Natural := 0;
      Trim_Selected    : Boolean := False;
   begin
      if Len = 0 then
         return False;
      end if;

      Selection_Status := Editor.Selection.Validate_Active_Selection_Range
        (S, Selection_Range);
      if Selection_Status = Editor.Selection.Selection_Ok
        and then not S.Caret.Rect_Select_Active
        and then S.Caret.Carets.Length = 1
      then
         First_Row := Row_For_Buffer_Index (S, Selection_Range.Low);
         Last_Row := Row_For_Buffer_Index (S, Selection_Range.High - 1);
         Trim_Selected := True;
      end if;

      while Line_Start <= Len loop
         I := Line_Start;

         while I < Len
           and then Text_Buffer.Character_At (S.Buffer, I) /= ASCII.LF
         loop
            I := I + 1;
         end loop;

         Line_End := I;

         if (not Trim_Selected)
           or else (Row >= First_Row and then Row <= Last_Row)
         then
            if Line_End > Line_Start
              and then Is_Trailing_Whitespace_Character
                (Text_Buffer.Character_At (S.Buffer, Line_End - 1))
            then
               return True;
            end if;
         end if;

         exit when I >= Len;
         Line_Start := I + 1;
         Row := Row + 1;
      end loop;

      return False;
   end Trim_Trailing_Whitespace_Would_Change;

   function Editing_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Undo =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif not Editor.Buffers.Global_Registry_Current_For (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_edits_to_undo"));
            elsif Editor.History.Undo_Stack.Is_Empty then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_edits_to_undo"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Redo =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif not Editor.Buffers.Global_Registry_Current_For (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_edits_to_redo"));
            elsif Editor.History.Redo_Stack.Is_Empty then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_edits_to_redo"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Edit_History_Clear =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif Editor.History.Undo_Stack.Is_Empty
              and then Editor.History.Redo_Stack.Is_Empty
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_edit_history_to_clear"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Copy
            | Editor.Command_Ids.Command_Cut =>
            return Editor.Executor.Clipboard.Copy_Cut_Availability (S);

         when Editor.Command_Ids.Command_Paste =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif not Editor.Clipboard.Has_Text then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.clipboard_is_empty"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Clipboard_Clear =>
            if not Editor.Clipboard.Has_Text then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.clipboard_is_empty"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Selection_Delete =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif S.Caret.Carets.Length = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_caret_location"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Format_Buffer =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif S.Caret.Carets.Length = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_caret_location"));
            elsif not Trim_Trailing_Whitespace_Would_Change (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_trailing_whitespace"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Format_Selected_Text =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif S.Caret.Carets.Length = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_caret_location"));
            elsif not Editor.Selection.Has_Selection (S)
              and then not S.Caret.Rect_Select_Active
            then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_selection"));
            elsif not Trim_Trailing_Whitespace_Would_Change (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_trailing_whitespace"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next =>
            if not Has_Buffer (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_active_buffer_sentence"));
            elsif S.Caret.Carets.Length = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_caret_location"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Line_Delete
            | Editor.Command_Ids.Command_Line_Duplicate
            | Editor.Command_Ids.Command_Line_Move_Up
            | Editor.Command_Ids.Command_Line_Move_Down
            | Editor.Command_Ids.Command_Indent_Increase
            | Editor.Command_Ids.Command_Indent_Decrease
            | Editor.Command_Ids.Command_Comment_Line
            | Editor.Command_Ids.Command_Uncomment_Line
            | Editor.Command_Ids.Command_Toggle_Line_Comment
            | Editor.Command_Ids.Command_Line_Join_Next
            | Editor.Command_Ids.Command_Line_Split_At_Caret
            =>
            return Editor.Executor.Line_Edit_Commands.Line_Edit_Command_Availability
              (S, Id);

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.not_an_editing_command"));
      end case;
   end Editing_Command_Availability;

   procedure Report_Clipboard_Status
     (S       : in out Editor.State.State_Type;
      Command : Editor.Command_Ids.Command_Id)
   is
      pragma Unreferenced (Command);
      Status : constant Editor.Executor.Clipboard.Clipboard_Execution_Status :=
        Editor.Executor.Clipboard.Last_Status;
   begin
      case Status is
         when Editor.Executor.Clipboard.Clipboard_Copied =>
            Report_Success (S, Localization.Text ("ui.copied_selection"));
         when Editor.Executor.Clipboard.Clipboard_Cut =>
            Report_Success (S, Localization.Text ("ui.cut_selection"));
         when Editor.Executor.Clipboard.Clipboard_Pasted =>
            Report_Success (S, Localization.Text ("ui.pasted_clipboard"));
         when Editor.Executor.Clipboard.Clipboard_Cleared =>
            Report_Success (S, Localization.Text ("ui.clipboard_cleared"));
         when Editor.Executor.Clipboard.Clipboard_No_Active_Buffer =>
            Report_Info (S, Localization.Text ("ui.no_active_buffer_sentence"));
         when Editor.Executor.Clipboard.Clipboard_No_Selected_Text =>
            Report_Info (S, Localization.Text ("ui.no_selected_text"));
         when Editor.Executor.Clipboard.Clipboard_Invalid_Selection =>
            Report_Info (S, Localization.Text ("ui.invalid_selection"));
         when Editor.Executor.Clipboard.Clipboard_Selection_Not_Supported =>
            Report_Info (S, Localization.Text ("ui.clipboard_selection_must_be_single_line"));
         when Editor.Executor.Clipboard.Clipboard_Text_Not_Supported =>
            Report_Info (S, Localization.Text ("ui.clipboard_text_must_be_single_line"));
         when Editor.Executor.Clipboard.Clipboard_No_Text =>
            Report_Info (S, Localization.Text ("ui.clipboard_is_empty"));
         when Editor.Executor.Clipboard.Clipboard_Copy_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_copy_selection"));
         when Editor.Executor.Clipboard.Clipboard_Cut_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_cut_selection"));
         when Editor.Executor.Clipboard.Clipboard_Paste_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_paste_clipboard"));
         when Editor.Executor.Clipboard.Clipboard_Nothing_To_Clear =>
            Report_Info (S, Localization.Text ("ui.no_clipboard_to_clear"));
      end case;
   end Report_Clipboard_Status;

   procedure Report_Line_Edit_Status
     (S       : in out Editor.State.State_Type;
      Command : Editor.Command_Ids.Command_Id;
      Status  : Editor.Executor.Edits.Line_Edit_Status)
   is
   begin
      case Status is
         when Editor.Executor.Edits.Line_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_line"));
         when Editor.Executor.Edits.Line_Duplicated =>
            Report_Success (S, Localization.Text ("ui.duplicated_line"));
         when Editor.Executor.Edits.Line_Moved_Up =>
            Report_Success (S, Localization.Text ("ui.moved_line_up"));
         when Editor.Executor.Edits.Line_Moved_Down =>
            Report_Success (S, Localization.Text ("ui.moved_line_down"));
         when Editor.Executor.Edits.Line_Indented =>
            Report_Success (S, Localization.Text ("ui.indented_line"));
         when Editor.Executor.Edits.Line_Outdented =>
            Report_Success (S, Localization.Text ("ui.outdented_line"));
         when Editor.Executor.Edits.Line_Commented =>
            Report_Success (S, Localization.Text ("ui.commented_line"));
         when Editor.Executor.Edits.Line_Uncommented =>
            Report_Success (S, Localization.Text ("ui.uncommented_line"));
         when Editor.Executor.Edits.Line_Joined =>
            Report_Success (S, Localization.Text ("ui.joined_line"));
         when Editor.Executor.Edits.Line_Split =>
            Report_Success (S, Localization.Text ("ui.split_line"));
         when Editor.Executor.Edits.Trailing_Whitespace_Trimmed =>
            Report_Success (S, Localization.Text ("ui.trimmed_trailing_whitespace"));
         when Editor.Executor.Edits.Text_Inserted =>
            Report_Success (S, Localization.Text ("ui.inserted_text"));
         when Editor.Executor.Edits.Selection_Replaced =>
            Report_Success (S, Localization.Text ("ui.replaced_selection"));
         when Editor.Executor.Edits.Previous_Character_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_previous_character"));
         when Editor.Executor.Edits.Next_Character_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_next_character"));
         when Editor.Executor.Edits.Previous_Word_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_previous_word"));
         when Editor.Executor.Edits.Next_Word_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_next_word"));
         when Editor.Executor.Edits.Selection_Deleted =>
            Report_Success (S, Localization.Text ("ui.deleted_selection"));
         when Editor.Executor.Edits.Nothing_Selected =>
            Report_Info (S, Localization.Text ("ui.nothing_selected"));
         when Editor.Executor.Edits.Invalid_Selection =>
            Report_Error (S, Localization.Text ("ui.invalid_selection"));
         when Editor.Executor.Edits.Selection_Delete_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_selection"));
         when Editor.Executor.Edits.No_Active_Buffer =>
            Report_Info (S, Localization.Text ("ui.no_active_buffer_sentence"));
         when Editor.Executor.Edits.Nothing_To_Insert =>
            Report_Info (S, Localization.Text ("ui.nothing_to_insert"));
         when Editor.Executor.Edits.Invalid_Text_Input =>
            Report_Error (S, Localization.Text ("ui.invalid_text_input"));
         when Editor.Executor.Edits.Text_Insert_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_insert_text"));
         when Editor.Executor.Edits.Line_Already_Commented =>
            Report_Info (S, Localization.Text ("ui.line_already_commented"));
         when Editor.Executor.Edits.Nothing_To_Delete =>
            Report_Info (S, Localization.Text ("ui.nothing_to_delete"));
         when Editor.Executor.Edits.Nothing_To_Duplicate =>
            Report_Info (S, Localization.Text ("ui.nothing_to_duplicate"));
         when Editor.Executor.Edits.Nothing_To_Indent =>
            Report_Info (S, Localization.Text ("ui.nothing_to_indent"));
         when Editor.Executor.Edits.Nothing_To_Outdent =>
            Report_Info (S, Localization.Text ("ui.nothing_to_outdent"));
         when Editor.Executor.Edits.Nothing_To_Comment =>
            Report_Info (S, Localization.Text ("ui.nothing_to_comment"));
         when Editor.Executor.Edits.Nothing_To_Uncomment =>
            Report_Info (S, Localization.Text ("ui.nothing_to_uncomment"));
         when Editor.Executor.Edits.Nothing_To_Join =>
            Report_Info (S, Localization.Text ("ui.nothing_to_join"));
         when Editor.Executor.Edits.Nothing_To_Split =>
            Report_Info (S, Localization.Text ("ui.nothing_to_split"));
         when Editor.Executor.Edits.Nothing_To_Trim =>
            Report_Info (S, Localization.Text ("ui.nothing_to_trim"));
         when Editor.Executor.Edits.Comment_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_comment_line"));
         when Editor.Executor.Edits.Uncomment_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_uncomment_line"));
         when Editor.Executor.Edits.Line_Join_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_join_line"));
         when Editor.Executor.Edits.Line_Split_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_split_line"));
         when Editor.Executor.Edits.Trim_Trailing_Whitespace_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_trim_trailing_whitespace"));
         when Editor.Executor.Edits.Delete_Previous_Character_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_previous_character"));
         when Editor.Executor.Edits.Delete_Next_Character_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_next_character"));
         when Editor.Executor.Edits.Delete_Previous_Word_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_previous_word"));
         when Editor.Executor.Edits.Delete_Next_Word_Failed =>
            Report_Error (S, Localization.Text ("ui.could_not_delete_next_word"));
         when Editor.Executor.Edits.Already_First_Line =>
            Report_Info (S, Localization.Text ("ui.already_at_first_line"));
         when Editor.Executor.Edits.Already_Last_Line =>
            Report_Info (S, Localization.Text ("ui.already_at_last_line"));
         when Editor.Executor.Edits.No_Caret_Location =>
            Report_Info (S, Localization.Text ("ui.no_caret_location"));
         when Editor.Executor.Edits.Line_Edit_Failed =>
            case Command is
               when Editor.Command_Ids.Command_Line_Delete =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_line"));
               when Editor.Command_Ids.Command_Line_Duplicate =>
                  Report_Error (S, Localization.Text ("ui.could_not_duplicate_line"));
               when Editor.Command_Ids.Command_Line_Move_Up =>
                  Report_Error (S, Localization.Text ("ui.could_not_move_line_up"));
               when Editor.Command_Ids.Command_Line_Move_Down =>
                  Report_Error (S, Localization.Text ("ui.could_not_move_line_down"));
               when Editor.Command_Ids.Command_Indent_Increase =>
                  Report_Error (S, Localization.Text ("ui.could_not_indent_line"));
               when Editor.Command_Ids.Command_Indent_Decrease =>
                  Report_Error (S, Localization.Text ("ui.could_not_outdent_line"));
               when Editor.Command_Ids.Command_Comment_Line
                  | Editor.Command_Ids.Command_Toggle_Line_Comment =>
                  Report_Error (S, Localization.Text ("ui.could_not_comment_line"));
               when Editor.Command_Ids.Command_Uncomment_Line =>
                  Report_Error (S, Localization.Text ("ui.could_not_uncomment_line"));
               when Editor.Command_Ids.Command_Line_Join_Next =>
                  Report_Error (S, Localization.Text ("ui.could_not_join_line"));
               when Editor.Command_Ids.Command_Line_Split_At_Caret =>
                  Report_Error (S, Localization.Text ("ui.could_not_split_line"));
               when Editor.Command_Ids.Command_Trim_Trailing_Whitespace =>
                  Report_Error (S, Localization.Text ("ui.could_not_trim_trailing_whitespace"));
               when Editor.Command_Ids.Command_Format_Buffer =>
                  Report_Error (S, Localization.Text ("ui.could_not_format_buffer"));
               when Editor.Command_Ids.Command_Format_Selected_Text =>
                  Report_Error (S, Localization.Text ("ui.could_not_format_selection"));
               when Editor.Command_Ids.Command_Char_Delete_Previous =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_previous_character"));
               when Editor.Command_Ids.Command_Char_Delete_Next =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_next_character"));
               when Editor.Command_Ids.Command_Word_Delete_Previous =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_previous_word"));
               when Editor.Command_Ids.Command_Word_Delete_Next =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_next_word"));
               when Editor.Command_Ids.Command_Selection_Delete =>
                  Report_Error (S, Localization.Text ("ui.could_not_delete_selection"));
               when others =>
                  Report_Error (S, Localization.Text ("ui.could_not_edit_line"));
            end case;
         when Editor.Executor.Edits.Line_Edit_None =>
            null;
      end case;
   end Report_Line_Edit_Status;

   function Execute_Editing_Command
     (S     : in out Editor.State.State_Type;
      Id    : Editor.Command_Ids.Command_Id;
      Shift : Boolean := False)
      return Editor.Command_Execution.Command_Execution_Result
   is
      Before_Messages : constant Natural := Editor.Messages.Count (S.Panel.Messages);
      Cmd             : Editor.Commands.Payloads.Command;
      Line_Status     : Editor.Executor.Edits.Line_Edit_Status;

      function Result_After_Command
        (Command : Editor.Command_Ids.Command_Id)
         return Editor.Command_Execution.Command_Execution_Result
      is
         Found : Boolean := False;
         Msg   : Editor.Messages.Editor_Message;
      begin
         if Editor.Messages.Count (S.Panel.Messages) > Before_Messages then
            Msg := Editor.Messages.Active_Message (S.Panel.Messages, Found);
            if Found then
               if Editor.Messages.Severity (Msg) =
                 Editor.Messages.Error_Message
               then
                  return Editor.Command_Execution.Failed (Command);
               elsif Editor.Messages.Severity (Msg) =
                 Editor.Messages.Warning_Message
               then
                  return Editor.Command_Execution.Unavailable (Command);
               end if;
            end if;
         end if;

         return Editor.Command_Execution.Executed (Command);
      end Result_After_Command;
   begin
      case Id is
         when Editor.Command_Ids.Command_Undo =>
            Cmd := Editor.Commands.Payloads.Command_For_Id (Id, Shift);
            Editor.Executor.History.Clear_Operation_Status;
            Editor.Executor.Execute_No_Log (S, Cmd);
            Editor.Buffers.Sync_Global_Active_From_State (S);
            if Editor.Executor.History.Last_Operation_Failed then
               Report_Error (S, Localization.Text ("ui.could_not_undo_edit"));
            else
               Report_Success (S, Localization.Text ("ui.undid_edit"));
            end if;
            Editor.Render_Cache.Invalidate_All;
            return Result_After_Command (Id);

         when Editor.Command_Ids.Command_Redo =>
            Cmd := Editor.Commands.Payloads.Command_For_Id (Id, Shift);
            Editor.Executor.History.Clear_Operation_Status;
            Editor.Executor.Execute_No_Log (S, Cmd);
            Editor.Buffers.Sync_Global_Active_From_State (S);
            if Editor.Executor.History.Last_Operation_Failed then
               Report_Error (S, Localization.Text ("ui.could_not_redo_edit"));
            else
               Report_Success (S, Localization.Text ("ui.redid_edit"));
            end if;
            Editor.Render_Cache.Invalidate_All;
            return Result_After_Command (Id);

         when Editor.Command_Ids.Command_Edit_History_Clear =>
            Editor.History.Undo_Stack.Clear;
            Editor.History.Redo_Stack.Clear;
            Editor.Buffers.Sync_Global_Active_From_State (S);
            Report_Success (S, Localization.Text ("ui.undo_history_cleared"));
            Editor.Render_Cache.Invalidate_All;
            return Result_After_Command (Id);

         when Editor.Command_Ids.Command_Copy
            | Editor.Command_Ids.Command_Cut
            | Editor.Command_Ids.Command_Paste
            | Editor.Command_Ids.Command_Clipboard_Clear =>
            Cmd := Editor.Commands.Payloads.Command_For_Id (Id, Shift);
            Editor.Executor.Execute_No_Log (S, Cmd);
            if Id = Editor.Command_Ids.Command_Cut
              or else Id = Editor.Command_Ids.Command_Paste
            then
               Editor.Buffers.Sync_Global_Active_From_State (S);
            end if;
            Report_Clipboard_Status (S, Id);
            Editor.Render_Cache.Invalidate_All;
            return Result_After_Command (Id);

        when Editor.Command_Ids.Command_Selection_Delete
            | Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Format_Buffer
            | Editor.Command_Ids.Command_Format_Selected_Text
            | Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next =>
            Cmd := Editor.Commands.Payloads.Command_For_Id (Id, Shift);
            Editor.Executor.Execute_No_Log_With_Status (S, Cmd, Line_Status);
            Editor.Buffers.Sync_Global_Active_From_State (S);
            Report_Editing_Status (S, Id, Line_Status);
            Editor.Render_Cache.Invalidate_All;
            return Result_After_Command (Id);

         when Editor.Command_Ids.Command_Line_Delete
            | Editor.Command_Ids.Command_Line_Duplicate
            | Editor.Command_Ids.Command_Line_Move_Up
            | Editor.Command_Ids.Command_Line_Move_Down
            | Editor.Command_Ids.Command_Indent_Increase
            | Editor.Command_Ids.Command_Indent_Decrease
            | Editor.Command_Ids.Command_Comment_Line
            | Editor.Command_Ids.Command_Uncomment_Line
            | Editor.Command_Ids.Command_Toggle_Line_Comment
            | Editor.Command_Ids.Command_Line_Join_Next
            | Editor.Command_Ids.Command_Line_Split_At_Caret =>
            return Editor.Executor.Line_Edit_Commands.Execute_Line_Edit_Command
              (S, Id, Shift);

         when others =>
            return Editor.Command_Execution.No_Op (Id);
      end case;
   end Execute_Editing_Command;

end Editor.Executor.Editing_Commands;
