with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Editor.Buffers;
with Editor.Buffer_Switcher;
with Editor.Buffer_Switcher.Rows;
with Editor.Executor.Buffer_Switcher_Shared;
with Editor.Executor.Shared_Services;
with Editor.Render_Cache;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands is

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   procedure Report_Success
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Success;

   procedure Recompute_Buffer_Switcher
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher;

   procedure Normalize_Switcher_Preview_Target
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target;

   procedure Recompute_Buffer_Switcher_After_Selected_Action
     (S              : in out Editor.State.State_Type;
      Preferred_Id   : Editor.Buffers.Buffer_Id;
      Fallback_Index : Natural)
      renames Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher_After_Selected_Action;

   function Selected_Switcher_Buffer
     (S     : Editor.State.State_Type;
      Found : out Boolean) return Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row
   is
   begin
      return Editor.Buffer_Switcher.Selected_Row (S.Surface.Buffer_Switcher, Found);
   end Selected_Switcher_Buffer;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply
     (S : in out Editor.State.State_Type)
   is
      Applied   : Natural := 0;
      Remaining : Natural := 0;
      Fallback  : constant Natural :=
        Editor.Buffer_Switcher.Selected_Row_Index (S.Surface.Buffer_Switcher);
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_action"));
         return;
      end if;

      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Editor.Buffer_Switcher.Apply_Dirty_Pending_Marked_Close_Prune
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI, Applied, Remaining);

      Recompute_Buffer_Switcher_After_Selected_Action
        (S, Editor.Buffers.No_Buffer, Fallback);
      if Applied = 0 then
         Report_Info (S, Localization.Text ("ui.no_applicable_dirty_prune_targets"));
      else
         Report_Success
           (S, Localization.Text
                 ("ui.tpl.pruned_dirty_pending_close_targets", "applied",
                  Localization.Number (Applied)));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Confirm
     (S : in out Editor.State.State_Type)
   is
      Applied    : Natural := 0;
      Skipped    : Natural := 0;
      Remaining  : Natural := 0;
      Applicable : Natural := 0;
      Fallback   : constant Natural := Editor.Buffer_Switcher.Selected_Row_Index (S.Surface.Buffer_Switcher);
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
         return;
      end if;
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Applicable := Editor.Buffer_Switcher.Applicable_Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI);
      if Applicable = 0 then
         Report_Info (S, Localization.Text ("ui.no_applicable_dirty_prune_apply_targets"));
         return;
      end if;
      Editor.Buffer_Switcher.Confirm_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI, Applied, Skipped, Remaining);
      Recompute_Buffer_Switcher_After_Selected_Action
        (S, Editor.Buffers.No_Buffer, Fallback);
      if Applied = 0 then
         Report_Info (S, Localization.Text ("ui.no_applicable_dirty_prune_apply_targets"));
      elsif Skipped > 0 then
         Report_Success
           (S, Localization.Text
                 ("ui.tpl.pruned_dirty_prune_apply_targets_skipped",
                  Arguments =>
                    [Localization.Argument_Of ("applied", Localization.Number (Applied)),
                     Localization.Argument_Of ("skipped", Localization.Number (Skipped))]));
      else
         Report_Success
           (S, Localization.Text
                 ("ui.tpl.pruned_dirty_prune_apply_targets", "applied",
                  Localization.Number (Applied)));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Confirm;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Cancel
     (S : in out Editor.State.State_Type)
   is
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
         return;
      end if;
      Editor.Buffer_Switcher.Cancel_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher);
      Recompute_Buffer_Switcher (S);
      Normalize_Switcher_Preview_Target (S);
      Report_Info (S, Localization.Text ("ui.dirty_prune_apply_cancelled"));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Cancel;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Summary
     (S : in out Editor.State.State_Type)
   is
      Count      : Natural := 0;
      Applicable : Natural := 0;
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
         return;
      end if;
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Count := Editor.Buffer_Switcher.Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
        (S.Surface.Buffer_Switcher);
      Applicable := Editor.Buffer_Switcher.Applicable_Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI);
      Report_Info
        (S, Localization.Text
              ("ui.tpl.dirty_prune_apply_targets_still_applicable",
               Arguments =>
                 [Localization.Argument_Of ("count", Localization.Number (Count)),
                  Localization.Argument_Of ("applicable", Localization.Number (Applicable))]));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Summary;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Next
     (S : in out Editor.State.State_Type)
   is
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
      elsif Editor.Buffer_Switcher.Select_Next_Dirty_Prune_Apply_Target
        (S.Surface.Buffer_Switcher)
      then
         Normalize_Switcher_Preview_Target (S);
         Report_Success (S, Localization.Text ("ui.selected_next_dirty_prune_apply_target"));
      else
         Report_Info (S, Localization.Text ("ui.no_dirty_prune_apply_targets"));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Next;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Previous
     (S : in out Editor.State.State_Type)
   is
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
      elsif Editor.Buffer_Switcher.Select_Previous_Dirty_Prune_Apply_Target
        (S.Surface.Buffer_Switcher)
      then
         Normalize_Switcher_Preview_Target (S);
         Report_Success (S, Localization.Text ("ui.selected_previous_dirty_prune_apply_target"));
      else
         Report_Info (S, Localization.Text ("ui.no_dirty_prune_apply_targets"));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Previous;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Remove_Selected
     (S : in out Editor.State.State_Type)
   is
      Found     : Boolean := False;
      Row       : Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row;
      Removed   : Boolean := False;
      Remaining : Natural := 0;
      Fallback  : Natural := 0;
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
         return;
      end if;
      Row := Selected_Switcher_Buffer (S, Found);
      if not Found
        or else not Editor.Buffer_Switcher.Is_Dirty_Pending_Marked_Close_Prune_Apply_Target
          (S.Surface.Buffer_Switcher, Row.Id)
      then
         Report_Info (S, Localization.Text ("ui.selected_buffer_is_not_a_dirty_prune_apply_target"));
         return;
      end if;
      Fallback := Editor.Buffer_Switcher.Selected_Row_Index (S.Surface.Buffer_Switcher);
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Editor.Buffer_Switcher.Remove_Dirty_Pending_Marked_Close_Prune_Apply_Target
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI, Row.Id, Removed, Remaining);
      Recompute_Buffer_Switcher_After_Selected_Action
        (S, Editor.Buffers.No_Buffer, Fallback);
      if Remaining = 0 then
         Report_Info (S, Localization.Text
                           ("ui.tpl.removed_from_dirty_prune_apply_no_pending_dirty_pr", "display_label",
                            To_String (Row.Display_Label)));
      else
         Report_Success
           (S, Localization.Text
                 ("ui.tpl.removed_from_dirty_prune_apply", "display_label",
                  To_String (Row.Display_Label)));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Remove_Selected;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Restore_Last_Removed
     (S : in out Editor.State.State_Type)
   is
      Restored  : Boolean := False;
      Target    : Editor.Buffers.Buffer_Id := Editor.Buffers.No_Buffer;
      Name      : Unbounded_String := Null_Unbounded_String;
      Remaining : Natural := 0;
      Fallback  : constant Natural := Editor.Buffer_Switcher.Selected_Row_Index (S.Surface.Buffer_Switcher);
   begin
      if not Editor.Buffer_Switcher.Has_Removed_Dirty_Pending_Marked_Close_Prune_Apply_Targets
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_removed_dirty_prune_apply_targets"));
         return;
      end if;
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Editor.Buffer_Switcher.Restore_Last_Removed_Dirty_Pending_Marked_Close_Prune_Apply_Target
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI, Restored, Target, Name, Remaining);
      if not Restored then
         Report_Info (S, Localization.Text
                           ("ui.tpl.could_not_restore_buffer_is_no_longer_open", "name",
                            To_String (Name)));
         return;
      end if;
      Recompute_Buffer_Switcher_After_Selected_Action (S, Target, Fallback);
      Report_Success (S, Localization.Text ("ui.tpl.restored_to_dirty_prune_apply", "name", To_String (Name)));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Restore_Last_Removed;

   procedure Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Clear_Stale
     (S : in out Editor.State.State_Type)
   is
      Cleared   : Natural := 0;
      Remaining : Natural := 0;
   begin
      if not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
        (S.Surface.Buffer_Switcher)
      then
         Report_Info (S, Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
         return;
      end if;
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Editor.Buffer_Switcher.Clear_Stale_Dirty_Pending_Marked_Close_Prune_Apply_Targets
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI, Cleared, Remaining);
      Recompute_Buffer_Switcher (S);
      Normalize_Switcher_Preview_Target (S);
      if Cleared = 0 then
         Report_Info (S, Localization.Text ("ui.no_stale_dirty_prune_apply_targets"));
      else
         Report_Info (S, Localization.Text
                           ("ui.tpl.cleared_stale_dirty_prune_apply_target", "cleared",
                            Localization.Number (Cleared)));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Clear_Stale;

end Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands;
