with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Classification;
with Editor.Commands.Descriptor_Metadata;
with Ada.Containers;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Text_Buffer;
with Editor.Cursors;
with Editor.Selection;
with Editor.Pending_Transitions;
with Editor.Overlay_Focus;

with Editor.Commands.Audits;
with Editor.Localization;


package body Editor.Core_Editing_Workflow is

   use type Editor.Cursors.Cursor_Index;
   use type Ada.Containers.Count_Type;
   use type Editor.Command_Ids.Command_Id;
   use type Editor.Pending_Transitions.Pending_Transition_Kind;
   use type Editor.Overlay_Focus.Overlay_Target;

   function Has_Caret (S : Editor.State.State_Type) return Boolean is
   begin
      return S.Caret.Carets.Length > 0;
   end Has_Caret;

   function Has_File_Path (S : Editor.State.State_Type) return Boolean is
   begin
      return S.Buffer_Lifecycle.File_Info.Has_Path and then Length (S.Buffer_Lifecycle.File_Info.Path) > 0;
   end Has_File_Path;

   function Buffer_Dirty_Label
     (S : Editor.State.State_Type) return String is
   begin
      if S.Buffer_Lifecycle.File_Info.Dirty then
         if S.Buffer_Lifecycle.File_Info.Last_Save_Failed then
            return Localization.Text ("ui.dirty_save_failed");
         else
            return Localization.Text ("ui.core_editing_workflow.dirty");
         end if;
      elsif S.Buffer_Lifecycle.File_Info.Last_Save_Failed then
         --  A clean buffer can still surface a past lifecycle failure until the
         --  retained lifecycle cleanup path clears it.  Do not treat this as a
         --  dirty buffer and do not clear the flag here.
         return Localization.Text ("ui.clean_previous_save_failed");
      else
         return Localization.Text ("ui.clean");
      end if;
   end Buffer_Dirty_Label;

   function Buffer_File_State_Label
     (S : Editor.State.State_Type) return String is
   begin
      if Has_File_Path (S) then
         return Localization.Text ("ui.file_backed");
      else
         return Localization.Text ("ui.unbacked_buffer");
      end if;
   end Buffer_File_State_Label;


   function Is_Core_Editing_Command
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_File
            | Editor.Command_Ids.Command_New_Buffer
            | Editor.Command_Ids.Command_Close_Active_Buffer
            | Editor.Command_Ids.Command_Reopen_Closed_Buffer
            | Editor.Command_Ids.Command_Close_Other_Buffers
            | Editor.Command_Ids.Command_Close_All_Clean_Buffers
            | Editor.Command_Ids.Command_Next_Buffer
            | Editor.Command_Ids.Command_Previous_Buffer
            | Editor.Command_Ids.Command_Previous_Recent_Buffer
            | Editor.Command_Ids.Command_Next_Recent_Buffer
            | Editor.Command_Ids.Command_Switch_Buffer
            | Editor.Command_Ids.Command_Save_File
            | Editor.Command_Ids.Command_Save_File_As
            | Editor.Command_Ids.Command_Save_All
            | Editor.Command_Ids.Command_Reload_Active_Buffer
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_Rename_Buffer_File
            | Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Copy_Buffer_File
            | Editor.Command_Ids.Command_Move_Buffer_File
            | Editor.Command_Ids.Command_Move_Left
            | Editor.Command_Ids.Command_Move_Right
            | Editor.Command_Ids.Command_Move_Up
            | Editor.Command_Ids.Command_Move_Down
            | Editor.Command_Ids.Command_Move_Line_Start
            | Editor.Command_Ids.Command_Move_Line_End
            | Editor.Command_Ids.Command_Move_Document_Start
            | Editor.Command_Ids.Command_Move_Document_End
            | Editor.Command_Ids.Command_Goto_Start
            | Editor.Command_Ids.Command_Goto_End
            | Editor.Command_Ids.Command_Goto_Line
            | Editor.Command_Ids.Command_Goto_Line_Toggle
            | Editor.Command_Ids.Command_Goto_Line_Prefill_Current
            | Editor.Command_Ids.Command_Goto_Line_Query_Set
            | Editor.Command_Ids.Command_Goto_Line_Query_Clear
            | Editor.Command_Ids.Command_Close_Goto_Line
            | Editor.Command_Ids.Command_Accept_Goto_Line
            | Editor.Command_Ids.Command_Move_Word_Left
            | Editor.Command_Ids.Command_Move_Word_Right
            | Editor.Command_Ids.Command_Page_Up
            | Editor.Command_Ids.Command_Page_Down
            | Editor.Command_Ids.Command_Select_Left
            | Editor.Command_Ids.Command_Select_Right
            | Editor.Command_Ids.Command_Select_Up
            | Editor.Command_Ids.Command_Select_Down
            | Editor.Command_Ids.Command_Start_Rectangular_Selection
            | Editor.Command_Ids.Command_Clear_Rectangular_Selection
            | Editor.Command_Ids.Command_Extend_Selection_Line_Up
            | Editor.Command_Ids.Command_Extend_Selection_Line_Down
            | Editor.Command_Ids.Command_Select_Word_Left
            | Editor.Command_Ids.Command_Select_Word_Right
            | Editor.Command_Ids.Command_Select_Word
            | Editor.Command_Ids.Command_Select_Line
            | Editor.Command_Ids.Command_Select_Line_Start
            | Editor.Command_Ids.Command_Select_Line_End
            | Editor.Command_Ids.Command_Select_Document_Start
            | Editor.Command_Ids.Command_Select_Document_End
            | Editor.Command_Ids.Command_Select_Page_Up
            | Editor.Command_Ids.Command_Select_Page_Down
            | Editor.Command_Ids.Command_Select_All
            | Editor.Command_Ids.Command_Selection_Clear
            | Editor.Command_Ids.Command_Selection_Delete
            | Editor.Command_Ids.Command_Copy
            | Editor.Command_Ids.Command_Cut
            | Editor.Command_Ids.Command_Paste
            | Editor.Command_Ids.Command_Undo
            | Editor.Command_Ids.Command_Redo
            | Editor.Command_Ids.Command_Edit_History_Clear
            | Editor.Command_Ids.Command_Insert_Newline
            | Editor.Command_Ids.Command_Line_Delete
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
            | Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Core_Editing_Command;

   function Is_Buffer_Lifecycle_Command
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_File
            | Editor.Command_Ids.Command_New_Buffer
            | Editor.Command_Ids.Command_Close_Active_Buffer
            | Editor.Command_Ids.Command_Reopen_Closed_Buffer
            | Editor.Command_Ids.Command_Close_Other_Buffers
            | Editor.Command_Ids.Command_Close_All_Clean_Buffers
            | Editor.Command_Ids.Command_Next_Buffer
            | Editor.Command_Ids.Command_Previous_Buffer
            | Editor.Command_Ids.Command_Previous_Recent_Buffer
            | Editor.Command_Ids.Command_Next_Recent_Buffer
            | Editor.Command_Ids.Command_Switch_Buffer =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Buffer_Lifecycle_Command;

   function Is_Caret_Navigation_Command
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Move_Left
            | Editor.Command_Ids.Command_Move_Right
            | Editor.Command_Ids.Command_Move_Up
            | Editor.Command_Ids.Command_Move_Down
            | Editor.Command_Ids.Command_Move_Line_Start
            | Editor.Command_Ids.Command_Move_Line_End
            | Editor.Command_Ids.Command_Move_Document_Start
            | Editor.Command_Ids.Command_Move_Document_End
            | Editor.Command_Ids.Command_Goto_Start
            | Editor.Command_Ids.Command_Goto_End
            | Editor.Command_Ids.Command_Goto_Line
            | Editor.Command_Ids.Command_Goto_Line_Toggle
            | Editor.Command_Ids.Command_Goto_Line_Prefill_Current
            | Editor.Command_Ids.Command_Goto_Line_Query_Set
            | Editor.Command_Ids.Command_Goto_Line_Query_Clear
            | Editor.Command_Ids.Command_Close_Goto_Line
            | Editor.Command_Ids.Command_Accept_Goto_Line
            | Editor.Command_Ids.Command_Move_Word_Left
            | Editor.Command_Ids.Command_Move_Word_Right
            | Editor.Command_Ids.Command_Page_Up
            | Editor.Command_Ids.Command_Page_Down =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Caret_Navigation_Command;

   function Is_Selection_Command
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Select_Left
            | Editor.Command_Ids.Command_Select_Right
            | Editor.Command_Ids.Command_Select_Up
            | Editor.Command_Ids.Command_Select_Down
            | Editor.Command_Ids.Command_Start_Rectangular_Selection
            | Editor.Command_Ids.Command_Clear_Rectangular_Selection
            | Editor.Command_Ids.Command_Extend_Selection_Line_Up
            | Editor.Command_Ids.Command_Extend_Selection_Line_Down
            | Editor.Command_Ids.Command_Select_Word_Left
            | Editor.Command_Ids.Command_Select_Word_Right
            | Editor.Command_Ids.Command_Select_Word
            | Editor.Command_Ids.Command_Select_Line
            | Editor.Command_Ids.Command_Select_Line_Start
            | Editor.Command_Ids.Command_Select_Line_End
            | Editor.Command_Ids.Command_Select_Document_Start
            | Editor.Command_Ids.Command_Select_Document_End
            | Editor.Command_Ids.Command_Select_Page_Up
            | Editor.Command_Ids.Command_Select_Page_Down
            | Editor.Command_Ids.Command_Select_All
            | Editor.Command_Ids.Command_Selection_Clear
            | Editor.Command_Ids.Command_Selection_Delete
            | Editor.Command_Ids.Command_Copy
            | Editor.Command_Ids.Command_Cut =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Selection_Command;

   function Is_Text_Editing_Command
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Selection_Delete
            | Editor.Command_Ids.Command_Cut
            | Editor.Command_Ids.Command_Paste
            | Editor.Command_Ids.Command_Undo
            | Editor.Command_Ids.Command_Redo
            | Editor.Command_Ids.Command_Edit_History_Clear
            | Editor.Command_Ids.Command_Insert_Newline
            | Editor.Command_Ids.Command_Line_Delete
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
            | Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Text_Editing_Command;

   function Mutates_Or_Replaces_Buffer_Text
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Save_File
            | Editor.Command_Ids.Command_Save_File_As
            | Editor.Command_Ids.Command_Save_All
            | Editor.Command_Ids.Command_Reload_Active_Buffer
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Selection_Delete
            | Editor.Command_Ids.Command_Cut
            | Editor.Command_Ids.Command_Paste
            | Editor.Command_Ids.Command_Undo
            | Editor.Command_Ids.Command_Redo
            | Editor.Command_Ids.Command_Edit_History_Clear
            | Editor.Command_Ids.Command_Insert_Newline
            | Editor.Command_Ids.Command_Line_Delete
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
            | Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next =>
            return True;
         when others =>
            return False;
      end case;
   end Mutates_Or_Replaces_Buffer_Text;

   function Requires_File_Backed_Buffer
     (Id : Editor.Command_Ids.Command_Id) return Boolean is
   begin
      case Id is
         when Editor.Command_Ids.Command_Save_File
            | Editor.Command_Ids.Command_Save_All
            | Editor.Command_Ids.Command_Reload_Active_Buffer
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_Rename_Buffer_File
            | Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Copy_Buffer_File
            | Editor.Command_Ids.Command_Move_Buffer_File =>
            return True;
         when others =>
            return False;
      end case;
   end Requires_File_Backed_Buffer;

   function Editing_Availability_Reason
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id) return String
   is
      Has_Buffer : constant Boolean := Has_Caret (S);
      Has_Selection : constant Boolean :=
        Editor.Selection.Has_Selection (S) or else S.Caret.Rect_Select_Active;
   begin
      case Id is
         when Editor.Command_Ids.No_Command =>
            return Localization.Text ("ui.no_command_selected");

         when Editor.Command_Ids.Command_Open_File
            | Editor.Command_Ids.Command_New_Buffer
            | Editor.Command_Ids.Command_Reopen_Closed_Buffer =>
            return "";

         when Editor.Command_Ids.Command_Save_File
            | Editor.Command_Ids.Command_Save_All
            | Editor.Command_Ids.Command_Reload_Active_Buffer
            | Editor.Command_Ids.Command_Revert_Active_Buffer
            | Editor.Command_Ids.Command_Rename_Buffer_File
            | Editor.Command_Ids.Command_Delete_Buffer_File
            | Editor.Command_Ids.Command_Copy_Buffer_File
            | Editor.Command_Ids.Command_Move_Buffer_File =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            elsif not Has_File_Path (S) then
               return Localization.Text ("ui.no_file_path_for_active_buffer");
            elsif Id = Editor.Command_Ids.Command_Reload_Active_Buffer
              and then S.Buffer_Lifecycle.File_Info.Dirty
            then
               return Localization.Text ("ui.dirty_buffer_cannot_be_reloaded");
            elsif Id = Editor.Command_Ids.Command_Revert_Active_Buffer
              and then not S.Buffer_Lifecycle.File_Info.Dirty
            then
               return Localization.Text ("ui.no_changes_to_revert");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Save_File_As =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Close_Active_Buffer
            | Editor.Command_Ids.Command_Close_Other_Buffers =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            else
               --  dirty close commands are available at the
               --  command-surface level.  Execution opens an explicit
               --  save/discard/cancel dirty-close review before any close that
               --  could lose text, so the audit helper must not preserve the
               --  old hard-refusal reason.
               return "";
            end if;

         when Editor.Command_Ids.Command_Close_All_Clean_Buffers =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Next_Buffer
            | Editor.Command_Ids.Command_Previous_Buffer
            | Editor.Command_Ids.Command_Previous_Recent_Buffer
            | Editor.Command_Ids.Command_Next_Recent_Buffer
            | Editor.Command_Ids.Command_Switch_Buffer =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Copy
            | Editor.Command_Ids.Command_Cut =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            elsif not Has_Selection then
               return Localization.Text ("ui.no_selection");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Selection_Clear
            | Editor.Command_Ids.Command_Selection_Delete =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            elsif S.Caret.Carets.Length = 0 then
               return Localization.Text ("ui.no_caret_location");
            elsif not Has_Selection then
               return Localization.Text ("ui.no_selection");
            else
               return "";
            end if;

         when Editor.Command_Ids.Command_Move_Left
            | Editor.Command_Ids.Command_Move_Right
            | Editor.Command_Ids.Command_Move_Up
            | Editor.Command_Ids.Command_Move_Down
            | Editor.Command_Ids.Command_Move_Line_Start
            | Editor.Command_Ids.Command_Move_Line_End
            | Editor.Command_Ids.Command_Move_Document_Start
            | Editor.Command_Ids.Command_Move_Document_End
            | Editor.Command_Ids.Command_Goto_Start
            | Editor.Command_Ids.Command_Goto_End
            | Editor.Command_Ids.Command_Goto_Line
            | Editor.Command_Ids.Command_Goto_Line_Toggle
            | Editor.Command_Ids.Command_Goto_Line_Prefill_Current
            | Editor.Command_Ids.Command_Goto_Line_Query_Set
            | Editor.Command_Ids.Command_Goto_Line_Query_Clear
            | Editor.Command_Ids.Command_Close_Goto_Line
            | Editor.Command_Ids.Command_Accept_Goto_Line
            | Editor.Command_Ids.Command_Move_Word_Left
            | Editor.Command_Ids.Command_Move_Word_Right
            | Editor.Command_Ids.Command_Page_Up
            | Editor.Command_Ids.Command_Page_Down
            | Editor.Command_Ids.Command_Select_Left
            | Editor.Command_Ids.Command_Select_Right
            | Editor.Command_Ids.Command_Select_Up
            | Editor.Command_Ids.Command_Select_Down
            | Editor.Command_Ids.Command_Start_Rectangular_Selection
            | Editor.Command_Ids.Command_Clear_Rectangular_Selection
            | Editor.Command_Ids.Command_Extend_Selection_Line_Up
            | Editor.Command_Ids.Command_Extend_Selection_Line_Down
            | Editor.Command_Ids.Command_Select_Word_Left
            | Editor.Command_Ids.Command_Select_Word_Right
            | Editor.Command_Ids.Command_Select_Word
            | Editor.Command_Ids.Command_Select_Line
            | Editor.Command_Ids.Command_Select_Line_Start
            | Editor.Command_Ids.Command_Select_Line_End
            | Editor.Command_Ids.Command_Select_Document_Start
            | Editor.Command_Ids.Command_Select_Document_End
            | Editor.Command_Ids.Command_Select_Page_Up
            | Editor.Command_Ids.Command_Select_Page_Down
            | Editor.Command_Ids.Command_Select_All
            | Editor.Command_Ids.Command_Undo
            | Editor.Command_Ids.Command_Redo
            | Editor.Command_Ids.Command_Edit_History_Clear
            | Editor.Command_Ids.Command_Insert_Newline
            | Editor.Command_Ids.Command_Char_Delete_Previous
            | Editor.Command_Ids.Command_Char_Delete_Next
            | Editor.Command_Ids.Command_Word_Delete_Previous
            | Editor.Command_Ids.Command_Word_Delete_Next
            | Editor.Command_Ids.Command_Line_Delete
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
            | Editor.Command_Ids.Command_Trim_Trailing_Whitespace
            | Editor.Command_Ids.Command_Paste =>
            if not Has_Buffer then
               return Localization.Text ("ui.no_active_buffer_sentence");
            elsif S.Caret.Carets.Length = 0 then
               return Localization.Text ("ui.no_caret_location");
            else
               return "";
            end if;

         when others =>
            return "";
      end case;
   end Editing_Availability_Reason;

   function Carets_In_Bounds (S : Editor.State.State_Type) return Boolean is
      Len : constant Editor.Cursors.Cursor_Index :=
        Editor.Cursors.Cursor_Index (Text_Buffer.Length (S.Buffer));
   begin
      if S.Caret.Carets.Length = 0 then
         return False;
      end if;

      for C of S.Caret.Carets loop
         if C.Pos > Len or else C.Anchor > Len then
            return False;
         end if;
      end loop;

      return True;
   end Carets_In_Bounds;

   function Selection_In_Bounds (S : Editor.State.State_Type) return Boolean is
      Selection_Range  : Editor.Selection.Active_Selection_Range;
      Status : constant Editor.Selection.Selection_Validation_Status :=
        Editor.Selection.Validate_Active_Selection_Range (S, Selection_Range);
      Len    : constant Editor.Cursors.Cursor_Index :=
        Editor.Cursors.Cursor_Index (Text_Buffer.Length (S.Buffer));
   begin
      case Status is
         when Editor.Selection.Selection_Ok =>
            return Selection_Range.Low <= Selection_Range.High and then Selection_Range.High <= Len;
         when Editor.Selection.Selection_Empty =>
            return True;
         when others =>
            return not Editor.Selection.Has_Selection (S)
              and then not S.Caret.Rect_Select_Active;
      end case;
   end Selection_In_Bounds;

   function File_State_Coherent (S : Editor.State.State_Type) return Boolean is
   begin
      if S.Buffer_Lifecycle.File_Info.Has_Path then
         return Length (S.Buffer_Lifecycle.File_Info.Path) > 0
           and then Length (S.Buffer_Lifecycle.File_Info.Display_Name) > 0;
      else
         --  Unbacked buffers must not retain a path payload.  A display name is
         --  still required so render/palette/switcher projections can identify
         --  the buffer without fabricating one.
         return Length (S.Buffer_Lifecycle.File_Info.Path) = 0
           and then Length (S.Buffer_Lifecycle.File_Info.Display_Name) > 0;
      end if;
   end File_State_Coherent;

   function Dirty_State_Coherent (S : Editor.State.State_Type) return Boolean is
   begin
      if not S.Buffer_Lifecycle.File_Info.Baseline_Valid then
         return S.Buffer_Lifecycle.File_Info.Saved_Generation = 0
           or else S.Buffer_Lifecycle.File_Info.Saved_Generation <= S.Buffer_Lifecycle.Buffer_Revision;
      end if;

      return S.Buffer_Lifecycle.File_Info.Saved_Generation <= S.Buffer_Lifecycle.Buffer_Revision;
   end Dirty_State_Coherent;


   function Prompt_Boundary_Coherent (S : Editor.State.State_Type) return Boolean is
      function Is_File_Target_Prompt_Command
        (Id : Editor.Command_Ids.Command_Id) return Boolean is
      begin
         case Id is
            when Editor.Command_Ids.Command_Save_File_As
               | Editor.Command_Ids.Command_Rename_Buffer_File
               | Editor.Command_Ids.Command_Copy_Buffer_File
               | Editor.Command_Ids.Command_Move_Buffer_File
               | Editor.Command_Ids.Command_Delete_Buffer_File =>
               return True;
            when others =>
               return False;
         end case;
      end Is_File_Target_Prompt_Command;

      Prompt_Command_Coherent : constant Boolean :=
        (not S.Buffer_Lifecycle.File_Target_Prompt_Active)
        or else Is_File_Target_Prompt_Command (S.Buffer_Lifecycle.File_Target_Prompt_Command);
      Pending_Coherent : constant Boolean :=
        (not Editor.Pending_Transitions.Has_Pending (S.Workflow.Pending_Transitions))
        or else Editor.Pending_Transitions.Target_Kind (S.Workflow.Pending_Transitions) /=
          Editor.Pending_Transitions.No_Pending_Transition;
   begin
      --  Target prompts and dirty pending-transition guards are transient UI
      --  state.  They may block or parameterize a later Executor command, but
      --  they must not masquerade as a saved file path, saved baseline, dirty
      --  edit, or persisted editing payload.
      return Prompt_Command_Coherent and then Pending_Coherent;
   end Prompt_Boundary_Coherent;



   function Input_Bridge_Boundary_Coherent (S : Editor.State.State_Type) return Boolean is
      Active : constant Editor.Overlay_Focus.Overlay_Target :=
        Editor.Overlay_Focus.Active_Overlay (S.Panel.Overlay_Focus);
   begin
      --  A file target prompt owns typed path input while it is active.  It may
      --  be inspected without an active overlay in unit-level state fixtures,
      --  but it must never coexist underneath a different text-consuming
      --  overlay where ordinary typing could be misrouted into a buffer.
      if S.Buffer_Lifecycle.File_Target_Prompt_Active then
         return Active = Editor.Overlay_Focus.No_Overlay
           or else Active = Editor.Overlay_Focus.File_Target_Prompt_Overlay;
      end if;

      return True;
   end Input_Bridge_Boundary_Coherent;


   function Dirty_Close_Guard_Coherent (S : Editor.State.State_Type) return Boolean is
      Reason : constant String :=
        Editing_Availability_Reason
          (S, Editor.Command_Ids.Command_Close_Active_Buffer);
   begin
      --  moved dirty-close safety from availability-time refusal to
      --  Executor-owned confirmation.  The coherent state is therefore:
      --  no active buffer still reports no active buffer, while a dirty active
      --  buffer remains command-available and is guarded only when execution
      --  starts a transient dirty-close prompt.
      if not Has_Caret (S) then
         return Reason = "No active buffer.";
      else
         return Reason /= "Pending confirmation required";
      end if;
   end Dirty_Close_Guard_Coherent;

   function Audit_Core_Editing_Workflow
     (S : Editor.State.State_Type) return Core_Editing_Workflow_Result
   is
      Result : Core_Editing_Workflow_Result;
   begin
      Result.Active_Buffer_State_Coherent := Has_Caret (S);
      Result.File_State_Coherent := File_State_Coherent (S);
      Result.Dirty_State_Coherent := Dirty_State_Coherent (S);
      Result.Caret_State_Coherent := Carets_In_Bounds (S);
      Result.Selection_State_Coherent := Selection_In_Bounds (S);

      --  persistence boundary audit is local and conservative: the
      --  core editor state must not encode transient input prompts as saved
      --  file identity or saved baseline data.  Persistence tests still own
      --  serialization-specific checks.
      Result.Persistence_Boundary_Coherent :=
        Result.File_State_Coherent and then Result.Dirty_State_Coherent;

      --  Editing coherence is independent of Outline/Diagnostics/Build
      --  contents.  The audit therefore checks only that editing state can be
      --  inspected without requiring those transient surfaces to be repaired,
      --  refreshed, or cleared.
      Result.Transient_Boundary_Coherent := True;

      Result.Command_Availability_Coherent :=
        (Editing_Availability_Reason
           (S, Editor.Command_Ids.Command_Save_File)'Length = 0
         or else not Has_File_Path (S)
         or else not Has_Caret (S))
        and then
        (Editing_Availability_Reason
           (S, Editor.Command_Ids.Command_Reload_Active_Buffer) /=
         "Dirty buffer cannot be reloaded"
         or else S.Buffer_Lifecycle.File_Info.Dirty)
        and then
        (not Requires_File_Backed_Buffer
           (Editor.Command_Ids.Command_Save_File_As));

      Result.Prompt_Boundary_Coherent := Prompt_Boundary_Coherent (S);
      Result.Dirty_Close_Guard_Coherent := Dirty_Close_Guard_Coherent (S);
      Result.Caret_Command_Coverage_Coherent :=
        Is_Core_Editing_Command (Editor.Command_Ids.Command_Goto_Line)
        and then Is_Caret_Navigation_Command (Editor.Command_Ids.Command_Goto_Line)
        and then not Mutates_Or_Replaces_Buffer_Text (Editor.Command_Ids.Command_Goto_Line);
      Result.Selection_Command_Coverage_Coherent :=
        Is_Selection_Command (Editor.Command_Ids.Command_Select_All)
        and then Is_Selection_Command (Editor.Command_Ids.Command_Selection_Delete)
        and then not Is_Caret_Navigation_Command (Editor.Command_Ids.Command_Selection_Delete);
      Result.Text_Mutation_Command_Coverage_Coherent :=
        Is_Text_Editing_Command (Editor.Command_Ids.Command_Insert_Newline)
        and then Is_Text_Editing_Command (Editor.Command_Ids.Command_Indent_Increase)
        and then not Is_Text_Editing_Command (Editor.Command_Ids.Command_Save_File)
        and then Mutates_Or_Replaces_Buffer_Text (Editor.Command_Ids.Command_Revert_Active_Buffer);
      Result.Input_Bridge_Boundary_Coherent := Input_Bridge_Boundary_Coherent (S);

      Result.Coherent :=
        Result.Active_Buffer_State_Coherent
        and then Result.File_State_Coherent
        and then Result.Dirty_State_Coherent
        and then Result.Caret_State_Coherent
        and then Result.Selection_State_Coherent
        and then Result.Persistence_Boundary_Coherent
        and then Result.Transient_Boundary_Coherent
        and then Result.Command_Availability_Coherent
        and then Result.Prompt_Boundary_Coherent
        and then Result.Dirty_Close_Guard_Coherent
        and then Result.Caret_Command_Coverage_Coherent
        and then Result.Selection_Command_Coverage_Coherent
        and then Result.Text_Mutation_Command_Coverage_Coherent
        and then Result.Input_Bridge_Boundary_Coherent;

      return Result;
   end Audit_Core_Editing_Workflow;

   function Assert_Core_Editing_Workflow_Coherent
     (S : Editor.State.State_Type) return Boolean is
   begin
      return Audit_Core_Editing_Workflow (S).Coherent;
   end Assert_Core_Editing_Workflow_Coherent;

   function Assert_Text_Editing_Primitives_Coherent return Boolean is
      function User_Facing_Edit_Command
        (Id : Editor.Command_Ids.Command_Id) return Boolean is
      begin
         return Editor.Commands.Descriptor_Metadata.Has_Descriptor (Id)
           and then Editor.Commands.Audits.Descriptor_Is_Complete (Id)
           and then Editor.Commands.Classification.Is_Bindable_Command (Id)
           and then Editor.Commands.Classification.Visible_In_Command_Palette (Id);
      end User_Facing_Edit_Command;

      function User_Facing_Text_Mutation
        (Id : Editor.Command_Ids.Command_Id) return Boolean is
      begin
         return User_Facing_Edit_Command (Id)
           and then Is_Core_Editing_Command (Id)
           and then Is_Text_Editing_Command (Id)
           and then Mutates_Or_Replaces_Buffer_Text (Id);
      end User_Facing_Text_Mutation;

      function User_Facing_Caret_Command
        (Id : Editor.Command_Ids.Command_Id) return Boolean is
      begin
         return User_Facing_Edit_Command (Id)
           and then Is_Core_Editing_Command (Id)
           and then Is_Caret_Navigation_Command (Id)
           and then not Is_Text_Editing_Command (Id)
           and then not Mutates_Or_Replaces_Buffer_Text (Id);
      end User_Facing_Caret_Command;

      function User_Facing_Selection_Command
        (Id : Editor.Command_Ids.Command_Id) return Boolean is
      begin
         return User_Facing_Edit_Command (Id)
           and then Is_Core_Editing_Command (Id)
           and then Is_Selection_Command (Id)
           and then not Mutates_Or_Replaces_Buffer_Text (Id);
      end User_Facing_Selection_Command;
   begin
      return
        --  Undo/redo and grouped text-edit commands.
        User_Facing_Text_Mutation (Editor.Command_Ids.Command_Undo)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Redo)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Selection_Delete)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Line_Duplicate)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Line_Move_Up)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Line_Move_Down)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Line_Join_Next)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Line_Split_At_Caret)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Trim_Trailing_Whitespace)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Word_Delete_Previous)
        and then User_Facing_Text_Mutation (Editor.Command_Ids.Command_Word_Delete_Next)

        --  Word movement and selection-only commands remain non-mutating.
        and then User_Facing_Caret_Command (Editor.Command_Ids.Command_Move_Word_Left)
        and then User_Facing_Caret_Command (Editor.Command_Ids.Command_Move_Word_Right)
        and then User_Facing_Selection_Command (Editor.Command_Ids.Command_Select_Word_Left)
        and then User_Facing_Selection_Command (Editor.Command_Ids.Command_Select_Word_Right)
        and then User_Facing_Selection_Command (Editor.Command_Ids.Command_Select_Word)
        and then User_Facing_Selection_Command (Editor.Command_Ids.Command_Select_Line);
   end Assert_Text_Editing_Primitives_Coherent;

end Editor.Core_Editing_Workflow;
