with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Availability_Metadata;
with Editor.Commands.Payloads;
with Editor.Buffer_Switcher;
with Editor.Buffer_Switcher.Reviews;
with Editor.Buffer_Switcher.Rows;
with Editor.Buffers;
with Editor.Command_Execution;
with Editor.Executor;
with Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Commands;
with Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands;
with Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.Buffer_Switcher_Shared;
with Editor.Messages;
with Editor.Overlay_Focus;
with Editor.Render_Cache;
with Editor.Localization;

package body Editor.Executor.Buffer_Switcher_Pending_Mark_Commands is

   use type Editor.Buffers.Buffer_Id;
   use type Editor.Buffer_Switcher.Reviews.Pending_Marked_Action_Kind;
   use type Editor.Command_Ids.Command_Id;
   use type Editor.Command_Kinds.Command_Kind;
   use type Editor.Messages.Message_Severity;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   procedure Report_Success
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Success;

   function Active_Buffer_Switcher_Overlay
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return Editor.Overlay_Focus.Is_Active
        (S.Panel.Overlay_Focus, Editor.Overlay_Focus.Buffer_Switcher_Overlay)
        and then Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher);
   end Active_Buffer_Switcher_Overlay;

   function Selected_Row
     (S     : Editor.State.State_Type;
      Found : out Boolean) return Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row
   is
   begin
      return Editor.Executor.Buffer_Switcher_Shared.Selected_Switcher_Buffer (S, Found);
   end Selected_Row;

   function Selected_Pending_Close_Target_Availability
     (S              : Editor.State.State_Type;
      Required_Dirty : Boolean := False;
      Required_Pruned : Boolean := False)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
      Found : Boolean := False;
      Row   : Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row;
   begin
      if not Active_Buffer_Switcher_Overlay (S) then
         return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
      elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) /=
        Editor.Buffer_Switcher.Reviews.Pending_Marked_Close
      then
         return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_pending_marked_action"));
      end if;

      Row := Selected_Row (S, Found);
      if not Found
        or else Row.Id = Editor.Buffers.No_Buffer
        or else not Editor.Buffers.Global_Contains (Row.Id)
      then
         if Required_Dirty then
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_selected_dirty_pending_close_target"));
         elsif Required_Pruned then
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_selected_pruned_pending_close_target"));
         else
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_selected_pending_close_target"));
         end if;
      elsif not Editor.Buffer_Switcher.Is_Pending_Marked_Close_Target
        (S.Surface.Buffer_Switcher, Row.Id)
      then
         return Editor.Commands.Availability_Metadata.Unavailable
           (Localization.Text ("ui.selected_buffer_is_not_a_pending_close_target"));
      elsif Required_Dirty
        and then not Editor.Buffers.Is_Dirty
          (Editor.Buffers.Global_Registry_For_UI, Row.Id)
      then
         return Editor.Commands.Availability_Metadata.Unavailable
           (Localization.Text ("ui.selected_pending_close_target_is_not_dirty"));
      elsif Required_Pruned
        and then not Editor.Buffer_Switcher.Is_Pruned_Pending_Marked_Close_Target
          (S.Surface.Buffer_Switcher, Row.Id)
      then
         return Editor.Commands.Availability_Metadata.Unavailable
           (Localization.Text ("ui.selected_buffer_is_not_a_pruned_pending_close_target"));
      end if;

      return Editor.Commands.Availability_Metadata.Available;
   end Selected_Pending_Close_Target_Availability;

   function Buffer_Switcher_Pending_Mark_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Review_Show
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Review_Hide
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Summary =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Remove_Selected =>
            return Selected_Pending_Close_Target_Availability (S);

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Remove_Selected =>
            return Selected_Pending_Close_Target_Availability
              (S, Required_Dirty => True);

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Restore_Selected_Pruned =>
            return Selected_Pending_Close_Target_Availability
              (S, Required_Pruned => True);

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Restore_Last_Pruned =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            elsif not Editor.Buffer_Switcher.Has_Pruned_Pending_Marked_Close_Targets
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pruned_pending_close_targets"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Previous =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            elsif Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_marked_targets_remain_open"));
            end if;
            for I in 1 .. Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) loop
               if Editor.Buffer_Switcher.Row_Is_Pending_Marked_Target
                 (S.Surface.Buffer_Switcher,
                  Editor.Buffer_Switcher.Row_At (S.Surface.Buffer_Switcher, I).Id)
               then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_pending_marked_targets_remain_open"));

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Previous =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            end if;
            for I in 1 .. Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) loop
               declare
                  Row : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
                    Editor.Buffer_Switcher.Row_At (S.Surface.Buffer_Switcher, I);
               begin
                  if Row.Is_Dirty
                    and then Editor.Buffer_Switcher.Row_Is_Pending_Marked_Target
                      (S.Surface.Buffer_Switcher, Row.Id)
                  then
                     return Editor.Commands.Availability_Metadata.Available;
                  end if;
               end;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_dirty_pending_close_targets"));

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Preview =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) /=
              Editor.Buffer_Switcher.Reviews.Pending_Marked_Close
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Open_Dirty_Count
              (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI) = 0
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_dirty_pending_close_targets"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Confirm =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
            elsif Editor.Buffer_Switcher.Applicable_Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
              (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI) = 0
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_applicable_dirty_prune_apply_targets"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Cancel
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Previous
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Show
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Hide
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Remove_Selected
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Restore_Last_Removed
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Previous
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Clear_Stale
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Stale_Summary =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune_Apply
              (S.Surface.Buffer_Switcher)
              and then not Editor.Buffer_Switcher.Has_Removed_Dirty_Pending_Marked_Close_Prune_Apply_Targets
                (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_apply_confirmation"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Cancel
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Previous
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Show =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Hide =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Prune_Review
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.dirty_prune_preview_review_is_not_active"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Remove_Selected =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            else
               declare
                  Found : Boolean := False;
                  Row   : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
                    Selected_Row (S, Found);
               begin
                  if not Found or else Row.Id = Editor.Buffers.No_Buffer then
                     return Editor.Commands.Availability_Metadata.Unavailable
                       (Localization.Text ("ui.no_selected_dirty_prune_preview_target"));
                  elsif not Editor.Buffer_Switcher.Is_Dirty_Pending_Marked_Close_Prune_Target
                    (S.Surface.Buffer_Switcher, Row.Id)
                  then
                     return Editor.Commands.Availability_Metadata.Unavailable
                       (Localization.Text ("ui.selected_buffer_is_not_a_dirty_prune_preview_target"));
                  end if;
               end;
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Restore_Last_Removed =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Removed_Dirty_Pending_Marked_Close_Prune_Targets
              (S.Surface.Buffer_Switcher)
            then
               if Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
                 (S.Surface.Buffer_Switcher)
               then
                  return Editor.Commands.Availability_Metadata.Unavailable
                    (Localization.Text ("ui.no_removed_dirty_prune_preview_targets"));
               else
                  return Editor.Commands.Availability_Metadata.Unavailable
                    (Localization.Text ("ui.no_pending_dirty_prune_action"));
               end if;
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Summary =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
              and then not Editor.Buffer_Switcher.Has_Removed_Dirty_Pending_Marked_Close_Prune_Targets
                (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Previous =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Removed_Dirty_Pending_Marked_Close_Prune_Targets
              (S.Surface.Buffer_Switcher)
            then
               if Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
                 (S.Surface.Buffer_Switcher)
               then
                  return Editor.Commands.Availability_Metadata.Unavailable
                    (Localization.Text ("ui.no_open_removed_dirty_prune_preview_targets"));
               else
                  return Editor.Commands.Availability_Metadata.Unavailable
                    (Localization.Text ("ui.no_pending_dirty_prune_action"));
               end if;
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Clear_Stale =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            elsif not Editor.Buffer_Switcher.Has_Stale_Dirty_Pending_Marked_Close_Prune_Targets
              (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_stale_dirty_prune_preview_targets"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Stale_Summary =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Dirty_Pending_Marked_Close_Prune
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_dirty_prune_action"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Previous
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Review_Show =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            elsif not Editor.Buffer_Switcher.Has_Pruned_Pending_Marked_Close_Targets
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pruned_pending_close_targets"));
            elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Next
              or else Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Previous
            then
               for I in 1 .. Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) loop
                  if Editor.Buffer_Switcher.Is_Pruned_Pending_Marked_Close_Target
                    (S.Surface.Buffer_Switcher,
                     Editor.Buffer_Switcher.Row_At (S.Surface.Buffer_Switcher, I).Id)
                  then
                     return Editor.Commands.Availability_Metadata.Available;
                  end if;
               end loop;
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_open_pruned_pending_close_targets"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Pruned_Review_Hide =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffer_Switcher.Has_Pruned_Pending_Marked_Review
              (S.Surface.Buffer_Switcher)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.pruned_pending_review_not_active"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.not_a_buffer_switcher_pending_mark_command"));
      end case;
   end Buffer_Switcher_Pending_Mark_Command_Availability;

   procedure Execute_Buffer_Switcher_Pending_Mark_Summary
     (S : in out Editor.State.State_Type)
   is
      Captured_Count : constant Natural :=
        Editor.Buffer_Switcher.Pending_Marked_Target_Count (S.Surface.Buffer_Switcher);
      Open_Count : Natural := 0;
   begin
      if Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
        Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
      then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_pending_marked_action"));
         return;
      end if;
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Open_Count := Editor.Buffer_Switcher.Pending_Marked_Open_Count
        (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI);
      Editor.Executor.Shared_Services.Report_Info
        (S, Localization.Text
              ("ui.tpl.pending_marked_close_targets_still_open",
               Arguments =>
                 [Localization.Argument_Of ("captured_count", Localization.Number (Captured_Count)),
                  Localization.Argument_Of ("open_count", Localization.Number (Open_Count))]));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Pending_Mark_Summary;

   procedure Execute_Apply_Inspection_Command
     (S  : in out Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
   is
   begin
      if Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Show then
         Editor.Buffer_Switcher.Show_Dirty_Prune_Apply_Review
           (S.Surface.Buffer_Switcher);
         Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher (S);
         Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target (S);
         Report_Success (S, Localization.Text ("ui.dirty_prune_apply_review_shown"));
      elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Hide then
         Editor.Buffer_Switcher.Hide_Dirty_Prune_Apply_Review
           (S.Surface.Buffer_Switcher);
         Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher (S);
         Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target (S);
         Report_Success (S, Localization.Text ("ui.dirty_prune_apply_review_hidden"));
      elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Toggle then
         Editor.Buffer_Switcher.Toggle_Dirty_Prune_Apply_Review
           (S.Surface.Buffer_Switcher);
         Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher (S);
         Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target (S);
         Report_Success (S, Localization.Text ("ui.dirty_prune_apply_review_toggled"));
      elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Next then
         if Editor.Buffer_Switcher.Select_Next_Removed_Dirty_Prune_Apply_Target
           (S.Surface.Buffer_Switcher)
         then
            Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target (S);
            Report_Success
              (S, Localization.Text ("ui.selected_next_removed_dirty_prune_apply_target"));
         else
            Report_Info (S, Localization.Text ("ui.no_open_removed_dirty_prune_apply_targets"));
         end if;
      elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Previous then
         if Editor.Buffer_Switcher.Select_Previous_Removed_Dirty_Prune_Apply_Target
           (S.Surface.Buffer_Switcher)
         then
            Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target (S);
            Report_Success
              (S, Localization.Text ("ui.selected_previous_removed_dirty_prune_apply_target"));
         else
            Report_Info (S, Localization.Text ("ui.no_open_removed_dirty_prune_apply_targets"));
         end if;
      elsif Id = Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Stale_Summary then
         Editor.Buffers.Ensure_Global_Registry (S);
         Editor.Buffers.Sync_Global_Active_From_State (S);
         Report_Info
           (S,
            Localization.Text
              ("ui.tpl.dirty_prune_apply_stale_targets_of",
               Arguments =>
                 [Localization.Argument_Of
                    ("dirty_pending_marked_close_pru",
                     Localization.Number
                       (Editor.Buffer_Switcher.Dirty_Pending_Marked_Close_Prune_Apply_Stale_Target_Count
                          (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI))),
                  Localization.Argument_Of
                    ("dirty_pending_marked_close_pru_2",
                     Localization.Number (Editor.Buffer_Switcher.Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
                                            (S.Surface.Buffer_Switcher)))]));
      else
         Editor.Buffers.Ensure_Global_Registry (S);
         Editor.Buffers.Sync_Global_Active_From_State (S);
         Report_Info
           (S,
            Localization.Text
              ("ui.tpl.removed_dirty_prune_apply_targets_still_open",
               Arguments =>
                 [Localization.Argument_Of
                    ("removed_dirty_pending_marked_c",
                     Localization.Number
                       (Editor.Buffer_Switcher.Removed_Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
                          (S.Surface.Buffer_Switcher))),
                  Localization.Argument_Of
                    ("open_removed_dirty_pending_mar",
                     Localization.Number
                       (Editor.Buffer_Switcher.Open_Removed_Dirty_Pending_Marked_Close_Prune_Apply_Target_Count
                          (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI)))]));
      end if;
   end Execute_Apply_Inspection_Command;

   procedure Execute_Buffer_Switcher_Pending_Mark_Kind
     (S    : in out Editor.State.State_Type;
      Kind : Editor.Command_Kinds.Command_Kind)
   is
   begin
      case Kind is
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Review_Toggle =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Review_Toggle (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Review_Show =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Review_Show (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Review_Hide =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Review_Hide (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Next =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Next (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Previous =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Previous (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Summary =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Summary (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Remove_Selected =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Remove_Selected (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Restore_Last_Pruned =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Restore_Last_Pruned (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Summary =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Summary (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Next =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Next (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Previous =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Previous (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Review_Toggle =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Review_Toggle (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Review_Show =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Review_Show (S);
         when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Pruned_Review_Hide =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Pruned_Review_Hide (S);
        when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Restore_Selected_Pruned =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Review_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Restore_Selected_Pruned (S);
         when Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Summary
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Next
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Previous
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Remove_Selected
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Preview
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Cancel
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Summary
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Next
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Previous
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Toggle
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Show
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Review_Hide
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Remove_Selected
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Restore_Last_Removed
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Summary
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Next
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Removed_Previous
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Clear_Stale
            | Editor.Command_Kinds.Buffer_Switcher_Pending_Mark_Dirty_Prune_Stale_Summary =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Commands
              .Execute_Buffer_Switcher_Pending_Mark_Dirty_Kind (S, Kind);
         when others =>
            null;
      end case;
   end Execute_Buffer_Switcher_Pending_Mark_Kind;

   function Execute_Buffer_Switcher_Pending_Mark_Command
     (S  : in out Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Command_Execution.Command_Execution_Result
   is
      Before_Messages : constant Natural := Editor.Messages.Count (S.Panel.Messages);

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
         when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Show
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Review_Hide
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Summary
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Removed_Previous
            | Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Stale_Summary =>
            Execute_Apply_Inspection_Command (S, Id);

        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Confirm =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Confirm (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Cancel =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Cancel (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Summary =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Summary (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Next =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Next (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Previous =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Previous (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Remove_Selected =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Remove_Selected (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Restore_Last_Removed =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Restore_Last_Removed (S);
        when Editor.Command_Ids.Command_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Clear_Stale =>
            Editor.Executor.Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Commands.Execute_Buffer_Switcher_Pending_Mark_Dirty_Prune_Apply_Clear_Stale (S);

         when others =>
            Execute_Buffer_Switcher_Pending_Mark_Kind
              (S, Editor.Commands.Payloads.Command_For_Id (Id).Kind);
      end case;

      Editor.Render_Cache.Invalidate_All;
      return Result_After_Command (Id);
   end Execute_Buffer_Switcher_Pending_Mark_Command;

end Editor.Executor.Buffer_Switcher_Pending_Mark_Commands;
