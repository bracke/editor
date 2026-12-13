with Editor.State_Semantic;
with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Availability_Metadata;
with Editor.Commands.Payloads;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Text_Buffer;

with Editor.Buffers;
with Editor.Cursors;
with Editor.Executor;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.History;
with Editor.Render_Cache;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Semantic_Completion_Commands is

   use type Editor.State_Semantic.Semantic_Popup_Kind;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   function Semantic_Popup_Is_Active
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return S.Semantic.Popup.Active;
   end Semantic_Popup_Is_Active;

   function Is_Semantic_Identifier_Character
     (Code : Wide_Wide_Character) return Boolean
   is
      Pos : constant Natural := Wide_Wide_Character'Pos (Code);
   begin
      return (Pos >= Character'Pos ('A') and then Pos <= Character'Pos ('Z'))
        or else (Pos >= Character'Pos ('a') and then Pos <= Character'Pos ('z'))
        or else (Pos >= Character'Pos ('0') and then Pos <= Character'Pos ('9'))
        or else Code = '_';
   end Is_Semantic_Identifier_Character;

   procedure Clear_Semantic_Popup (S : in out Editor.State.State_Type) is
   begin
      S.Semantic.Popup :=
        (Active => False,
         Kind => Editor.State_Semantic.No_Semantic_Popup,
         Anchor_Row => 0,
         Anchor_Column => 0,
         Title => Null_Unbounded_String,
         Detail => Null_Unbounded_String,
         Item_Count => 0,
         Selected_Item => 0,
         Items => (others => (others => <>)));
   end Clear_Semantic_Popup;

   function Semantic_Completion_Popup_Is_Active
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return S.Semantic.Popup.Active
        and then S.Semantic.Popup.Kind = Editor.State_Semantic.Semantic_Completion_Popup
        and then S.Semantic.Popup.Item_Count > 0
        and then S.Semantic.Popup.Selected_Item in 1 .. S.Semantic.Popup.Item_Count;
   end Semantic_Completion_Popup_Is_Active;

   function Semantic_Completion_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Semantic_Completion_Select_Next
            | Editor.Command_Ids.Command_Semantic_Completion_Select_Previous
            | Editor.Command_Ids.Command_Semantic_Completion_Accept =>
            if Semantic_Completion_Popup_Is_Active (S) then
               return Editor.Commands.Availability_Metadata.Available;
            end if;
            return Editor.Commands.Availability_Metadata.Unavailable (
              Localization.Text ("ui.no_completion_menu_is_open"));

         when Editor.Command_Ids.Command_Semantic_Popup_Dismiss =>
            if Semantic_Popup_Is_Active (S) then
               return Editor.Commands.Availability_Metadata.Available;
            end if;
            return Editor.Commands.Availability_Metadata.Unavailable (
              Localization.Text ("ui.no_semantic_popup_is_open"));

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable (
              Localization.Text ("ui.unsupported_semantic_popup_completion_command"));
      end case;
   end Semantic_Completion_Command_Availability;

   procedure Execute_Semantic_Completion_Select
     (S    : in out Editor.State.State_Type;
      Next : Boolean)
   is
      Count : constant Natural := S.Semantic.Popup.Item_Count;
   begin
      if not Semantic_Completion_Popup_Is_Active (S) then
         return;
      end if;

      if Next then
         S.Semantic.Popup.Selected_Item :=
           (if S.Semantic.Popup.Selected_Item >= Count
            then 1
            else S.Semantic.Popup.Selected_Item + 1);
      else
         S.Semantic.Popup.Selected_Item :=
           (if S.Semantic.Popup.Selected_Item <= 1
            then Count
            else S.Semantic.Popup.Selected_Item - 1);
      end if;

      Editor.Render_Cache.Invalidate_All;
   end Execute_Semantic_Completion_Select;

   procedure Execute_Semantic_Popup_Dismiss (S : in out Editor.State.State_Type)
   is
   begin
      if not Semantic_Popup_Is_Active (S) then
         Report_Info (S, Localization.Text ("ui.no_semantic_popup_is_open"));
         Editor.Render_Cache.Invalidate_All;
         return;
      end if;

      Clear_Semantic_Popup (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Semantic_Popup_Dismiss;

   procedure Execute_Semantic_Completion_Accept
     (S : in out Editor.State.State_Type)
   is
      Label : Unbounded_String;
      Start_Pos : Natural;
      End_Pos   : Natural;
      Caret     : Natural;
      Len       : Natural;
      Cmd       : Editor.Commands.Payloads.Command;
      Before    : Editor.State.State_Type;
      Before_Text : Unbounded_String;
   begin
      if not Semantic_Completion_Popup_Is_Active (S) then
         Report_Info (S, Localization.Text ("ui.no_completion_menu_is_open"));
         Editor.Render_Cache.Invalidate_All;
         return;
      end if;

      Label :=
        S.Semantic.Popup.Items
          (Editor.State_Semantic.Semantic_Completion_Item_Index
             (S.Semantic.Popup.Selected_Item)).Label;
      if Length (Label) = 0 then
         return;
      end if;

      Len := Text_Buffer.Length (S.Buffer);
      Caret := Natural'Min (Natural (Editor.Executor.Safe_Caret (S)), Len);
      Start_Pos := Caret;
      End_Pos := Caret;

      while Start_Pos > 0
        and then Is_Semantic_Identifier_Character
          (Text_Buffer.Code_Point_At (S.Buffer, Start_Pos - 1))
      loop
         Start_Pos := Start_Pos - 1;
      end loop;

      while End_Pos < Len
        and then Is_Semantic_Identifier_Character
          (Text_Buffer.Code_Point_At (S.Buffer, End_Pos))
      loop
         End_Pos := End_Pos + 1;
      end loop;

      Cmd.Kind := Editor.Command_Kinds.Apply_Replace_Batch;
      Editor.Executor.Append_Replace_Op
        (Cmd,
         Editor.Cursors.Cursor_Index (Start_Pos),
         End_Pos - Start_Pos,
         Label);

      Editor.Buffers.Ensure_Global_Registry (S);
      Before := S;
      Before_Text := To_Unbounded_String (Editor.State.Current_Text (S));
      Editor.Executor.History.Apply_Replace_Batch_Command (S, Cmd);
      if Editor.State.Current_Text (S) /= To_String (Before_Text) then
         declare
            New_Pos : constant Editor.Cursors.Cursor_Index :=
              Editor.Cursors.Cursor_Index
                (Start_Pos
                 + Text_Buffer.UTF8_Code_Point_Count (To_String (Label)));
            C : Editor.Cursors.Caret_State := S.Caret.Carets (S.Caret.Carets.First_Index);
         begin
            C.Pos := New_Pos;
            C.Anchor := New_Pos;
            C.Virtual_Column := 0;
            C.Anchor_Virtual_Column := 0;
            S.Caret.Carets.Replace_Element (S.Caret.Carets.First_Index, C);
         end;
         Editor.State.Load_Text (Before, To_String (Before_Text));
         Editor.Executor.History.Log_Edit (Before, S, Cmd);
         Editor.Buffers.Sync_Global_Active_From_State (S);
      end if;

      Clear_Semantic_Popup (S);
      Editor.Executor.Shared_Services.Report_Info
        (S, Localization.Text ("ui.semantic_completion.accepted_completion", "label", To_String (Label)));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Semantic_Completion_Accept;

end Editor.Executor.Semantic_Completion_Commands;
