with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Availability_Metadata;
with Editor.Commands.Classification;
with Editor.Commands.Descriptors; use Editor.Commands.Descriptors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Build_Terminal_Ids;
with Editor.Executor;
with Editor.Keybindings;
with Editor.Settings;
with Editor.Panel_Focus;
with Editor.File_Tree_View;
with Editor.File_Tree;
with Editor.Buffers;
with Editor.Localization;


package body Editor.Lifecycle_Guidance is

   use type Editor.Commands.Descriptors.Command_Visibility;
   use type Editor.File_Tree.File_Tree_Node_Kind;
   use type Editor.Buffers.Buffer_Id;
   use type Editor.File_Tree.File_Tree_Node_Id;

   function Available
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id) return Boolean
   is
   begin
      return Editor.Commands.Availability_Metadata.Is_Available
        (Editor.Executor.Command_Availability (S, Id));
   end Available;

   function Show_Shortcuts
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return Editor.Settings.Command_Palette_Show_Keybindings (S.Configuration.Settings);
   end Show_Shortcuts;

   function Shortcut_Text
     (Command        : Editor.Command_Ids.Command_Id;
      Show_Shortcuts : Boolean) return String
   is
      Info : Editor.Keybindings.Command_Keybinding_Info;
   begin
      if not Show_Shortcuts
        or else not Editor.Commands.Classification.Is_Bindable_Command (Command)
        or else Editor.Commands.Build_Terminal_Ids.Is_Internal_Build_Test_Seam_Command (Command)
        or else Editor.Commands.Build_Terminal_Ids.Is_Public_Build_Command (Command)
      then
         return "";
      end if;

      Info := Editor.Keybindings.Primary_Binding_For_Command (Command);
      if Info.Has_Binding then
         return To_String (Info.Display);
      end if;
      return "";
   end Shortcut_Text;

   function With_Command_Shortcut
     (Text           : String;
      Command        : Editor.Command_Ids.Command_Id;
      Show_Shortcuts : Boolean) return String
   is
      Shortcut : constant String := Shortcut_Text (Command, Show_Shortcuts);
   begin
      if Shortcut'Length = 0 then
         return Text;
      else
         return Text & " [" & Shortcut & "]";
      end if;
   end With_Command_Shortcut;

   function With_Enter
     (Text           : String;
      Show_Shortcuts : Boolean) return String
   is
   begin
      if Show_Shortcuts then
         return Localization.Text ("ui.tpl.enter", "text", Text);
      else
         return Text;
      end if;
   end With_Enter;

   function Save_As_Supported return Boolean is
   begin
      return Editor.Commands.Descriptors.Descriptor
        (Editor.Command_Ids.Command_Save_File_As).Visibility =
          Editor.Commands.Descriptors.Palette_Command;
   end Save_As_Supported;

   function Status_Bar_Hint
     (S : Editor.State.State_Type) return String
   is
      Found : Boolean := False;
      Node_Id : Editor.File_Tree.File_Tree_Node_Id;
   begin
      if Editor.Panel_Focus.File_Tree_Has_Focus (S.Panel.Panel_Focus)
        and then Editor.File_Tree_View.Selected_Row_Index (S.Surface.File_Tree_View) /= 0
      then
         Node_Id := Editor.File_Tree_View.Node_For_Row
           (S.Surface.File_Tree,
            Editor.File_Tree_View.Selected_Row_Index (S.Surface.File_Tree_View),
            Found);
         if Found then
            return File_Tree_Row_Hint (S, Editor.File_Tree.Node (S.Surface.File_Tree, Node_Id));
         end if;
      end if;

      if S.Buffer_Lifecycle.File_Info.Dirty then
         if S.Buffer_Lifecycle.File_Info.Missing_Target_Surfaced then
            return Localization.Text ("ui.dirty_file_backing_file_missing");
         elsif S.Buffer_Lifecycle.File_Info.External_Change_Surfaced then
            return Localization.Text ("ui.dirty_file_conflict_pending");
         elsif S.Buffer_Lifecycle.File_Info.Unreadable_Target_Surfaced
           or else S.Buffer_Lifecycle.File_Info.Last_Reload_Failed
           or else S.Buffer_Lifecycle.File_Info.Last_Revert_Failed
         then
            return Localization.Text ("ui.dirty_file_backing_file_unreadable");
         elsif S.Buffer_Lifecycle.File_Info.Unwritable_Target_Surfaced then
            return Localization.Text ("ui.dirty_file_backing_file_not_writable");
         elsif S.Buffer_Lifecycle.File_Info.Has_Path
           and then S.Buffer_Lifecycle.File_Info.Last_Save_Failed
           and then Available (S, Editor.Command_Ids.Command_Save_File)
         then
            return With_Command_Shortcut
              (Localization.Text ("ui.dirty_file_retry_save_available"),
               Editor.Command_Ids.Command_Save_File, Show_Shortcuts (S));
         elsif S.Buffer_Lifecycle.File_Info.Blocked_Close_Surfaced then
            return With_Command_Shortcut
              (Localization.Text ("ui.close_blocked_save_before_close"),
               Editor.Command_Ids.Command_Save_File, Show_Shortcuts (S));
         elsif S.Buffer_Lifecycle.File_Info.Has_Path
           and then Available (S, Editor.Command_Ids.Command_Save_File)
         then
            return With_Command_Shortcut
              (Localization.Text ("ui.dirty_file_save_available"),
               Editor.Command_Ids.Command_Save_File, Show_Shortcuts (S));
         elsif S.Buffer_Lifecycle.File_Info.Has_Path then
            return Localization.Text ("ui.dirty_file_save_first");
         else
            return Localization.Text ("ui.untitled_dirty_buffer");
         end if;
      end if;

      if S.Buffer_Lifecycle.File_Info.Blocked_Close_Surfaced then
         return Localization.Text ("ui.close_block_resolved_clean_file");
      elsif S.Buffer_Lifecycle.File_Info.Missing_Target_Surfaced then
         return Localization.Text ("ui.missing_target_surfaced");
      elsif S.Buffer_Lifecycle.File_Info.External_Change_Surfaced then
         return Localization.Text ("ui.external_change_surfaced");
      elsif S.Buffer_Lifecycle.File_Info.Unreadable_Target_Surfaced
        or else S.Buffer_Lifecycle.File_Info.Last_Reload_Failed
        or else S.Buffer_Lifecycle.File_Info.Last_Revert_Failed
      then
         return Localization.Text ("ui.backing_file_unreadable");
      elsif S.Buffer_Lifecycle.File_Info.Unwritable_Target_Surfaced
        or else S.Buffer_Lifecycle.File_Info.Last_Save_Failed
      then
         return Localization.Text ("ui.backing_file_not_writable");
      elsif not S.Buffer_Lifecycle.File_Info.Has_Path then
         return Localization.Text ("ui.untitled_clean_buffer");
      elsif Available (S, Editor.Command_Ids.Command_Reload_Active_Buffer) then
         return With_Command_Shortcut
           (Localization.Text ("ui.clean_file_reload_available"), Editor.Command_Ids.Command_Reload_Active_Buffer,
            Show_Shortcuts (S));
      else
         return Localization.Text ("ui.clean_file");
      end if;
   end Status_Bar_Hint;

   function Open_Buffer_Row_Hint
     (S       : Editor.State.State_Type;
      Summary : Editor.Buffers.Buffer_Summary) return String
   is
      Show : constant Boolean := Show_Shortcuts (S);
   begin
      if Summary.Id = Editor.Buffers.No_Buffer then
         return "";
      elsif Summary.Is_Dirty then
         if Summary.Is_Active then
            --  completeness: row guidance is a projection of the
            --  open-buffer summary snapshot.  Even for the active row, use the
            --  supplied summary for lifecycle recovery markers so a row built
            --  from the buffer registry cannot fall back to stale active-state
            --  hints when the registry summary already carries the precise
            --  missing/unreadable/unwritable/external-change condition.
            if Summary.Missing_Target_Surfaced then
               return Localization.Text ("ui.unsaved_backing_file_missing_recover_before_close");
            elsif Summary.External_Change_Surfaced then
               return Localization.Text ("ui.unsaved_conflict_pending_resolve_before_close");
            elsif Summary.Unreadable_Target_Surfaced
              or else Summary.Last_Reload_Failed
              or else Summary.Last_Revert_Failed
            then
               return Localization.Text ("ui.unsaved_backing_file_unreadable_recover_before_close");
            elsif Summary.Unwritable_Target_Surfaced then
               return Localization.Text ("ui.unsaved_backing_file_not_writable_recover_before_close");
            elsif Summary.Has_Path
              and then Summary.Last_Save_Failed
              and then Available (S, Editor.Command_Ids.Command_Save_File)
            then
               return With_Command_Shortcut
                 (Localization.Text ("ui.unsaved_retry_save_available_normal_close_blocked"),
                  Editor.Command_Ids.Command_Save_File, Show);
            elsif Summary.Blocked_Close_Surfaced then
               return With_Command_Shortcut
                 (Localization.Text ("ui.unsaved_close_blocked_save_before_close"),
                  Editor.Command_Ids.Command_Save_File, Show);
            elsif Summary.Has_Path
              and then Available (S, Editor.Command_Ids.Command_Save_File)
            then
               return With_Command_Shortcut
                 (Localization.Text ("ui.unsaved_save_available_normal_close_blocked"),
                  Editor.Command_Ids.Command_Save_File, Show);
            elsif (not Summary.Has_Path)
              and then Save_As_Supported
              and then Available (S, Editor.Command_Ids.Command_Save_File_As)
            then
               return With_Command_Shortcut
                 (Localization.Text ("ui.unsaved_save_as_available_normal_close_blocked"),
                  Editor.Command_Ids.Command_Save_File_As, Show);
            else
               return Localization.Text ("ui.unsaved_normal_close_blocked");
            end if;
         else
            --  recovery markers describe why the dirty inactive
            --  buffer needs attention.  They must take precedence over the
            --  generic retry-save hint because save failures often set both
            --  Last_Save_Failed and a more specific missing/unwritable marker.
            if Summary.Missing_Target_Surfaced then
               return With_Enter (Localization.Text ("ui.unsaved_backing_file_missing_focus_to_recover"), Show);
            elsif Summary.External_Change_Surfaced then
               return With_Enter (Localization.Text ("ui.unsaved_conflict_pending_focus_to_resolve"), Show);
            elsif Summary.Unreadable_Target_Surfaced
              or else Summary.Last_Reload_Failed
              or else Summary.Last_Revert_Failed
            then
               return With_Enter (Localization.Text ("ui.unsaved_backing_file_unreadable_focus_to_recover"), Show);
            elsif Summary.Unwritable_Target_Surfaced then
               return With_Enter (Localization.Text ("ui.unsaved_backing_file_not_writable_focus_to_recover"), Show);
            elsif Summary.Last_Save_Failed and then Summary.Has_Path then
               return With_Enter (Localization.Text ("ui.unsaved_focus_to_retry_save_normal_close_blocked"), Show);
            elsif Summary.Blocked_Close_Surfaced then
               return With_Enter (Localization.Text ("ui.unsaved_close_blocked_for_this_buffer"), Show);
            else
               return With_Enter (Localization.Text ("ui.unsaved_focus_before_save_normal_close_blocked"), Show);
            end if;
         end if;
      elsif Summary.Missing_Target_Surfaced then
         return With_Enter (Localization.Text ("ui.backing_file_missing_focus_to_recover"), Show);
      elsif Summary.External_Change_Surfaced then
         return With_Enter (Localization.Text ("ui.external_change_surfaced_focus_to_resolve"), Show);
      elsif Summary.Unreadable_Target_Surfaced
        or else Summary.Last_Reload_Failed
        or else Summary.Last_Revert_Failed
      then
         return With_Enter (Localization.Text ("ui.backing_file_unreadable_focus_to_recover"), Show);
      elsif Summary.Unwritable_Target_Surfaced
        or else Summary.Last_Save_Failed
      then
         return With_Enter (Localization.Text ("ui.backing_file_not_writable_focus_to_recover"), Show);
      elsif Summary.Is_Active then
         if Available (S, Editor.Command_Ids.Command_Close_Active_Buffer) then
            return With_Command_Shortcut
              (Localization.Text ("ui.active_buffer_close_available"), Editor.Command_Ids.Command_Close_Active_Buffer,
               Show);
         else
            return Localization.Text ("ui.active_buffer");
         end if;
      else
         return With_Enter (Localization.Text ("ui.focus_existing_buffer"), Show);
      end if;
   end Open_Buffer_Row_Hint;

   function File_Tree_Row_Hint
     (S    : Editor.State.State_Type;
      Node : Editor.File_Tree.File_Tree_Node_Summary) return String
   is
      Show : constant Boolean := Show_Shortcuts (S);
      Found_Open : Boolean := False;
      Open_Id : Editor.Buffers.Buffer_Id := Editor.Buffers.No_Buffer;
      Summary : Editor.Buffers.Buffer_Summary;
   begin
      if Node.Id = Editor.File_Tree.No_File_Tree_Node then
         return "";
      elsif Node.Kind = Editor.File_Tree.Directory_Node then
         if Node.Is_Expanded then
            return With_Enter (Localization.Text ("ui.collapse_folder"), Show);
         else
            return With_Enter (Localization.Text ("ui.expand_folder"), Show);
         end if;
      end if;

      Open_Id := Editor.Buffers.Global_Find_By_Path
        (To_String (Node.Absolute_Path), Found_Open);

      if Found_Open then
         Summary := Editor.Buffers.Global_Summary_For (Open_Id);
         if Summary.Missing_Target_Surfaced then
            return With_Enter (Localization.Text ("ui.focus_open_buffer_with_missing_backing_file"), Show);
         elsif Summary.External_Change_Surfaced and then Summary.Is_Dirty then
            return With_Enter (Localization.Text ("ui.focus_open_buffer_with_conflict_pending"), Show);
         elsif Summary.External_Change_Surfaced then
            return With_Enter (Localization.Text ("ui.focus_open_buffer_with_external_change"), Show);
         elsif Summary.Unreadable_Target_Surfaced
           or else Summary.Last_Reload_Failed
           or else Summary.Last_Revert_Failed
         then
            return With_Enter (Localization.Text ("ui.focus_open_buffer_with_unreadable_backing_file"), Show);
         elsif Summary.Unwritable_Target_Surfaced
           or else Summary.Last_Save_Failed
         then
            return With_Enter (Localization.Text ("ui.focus_open_buffer_with_unwritable_backing_file"), Show);
         elsif Summary.Is_Dirty then
            return With_Enter (Localization.Text ("ui.focus_existing_unsaved_buffer"), Show);
         else
            return With_Enter (Localization.Text ("ui.focus_existing_buffer"), Show);
         end if;
      else
         return With_Enter (Localization.Text ("ui.open_file"), Show);
      end if;
   end File_Tree_Row_Hint;

end Editor.Lifecycle_Guidance;
