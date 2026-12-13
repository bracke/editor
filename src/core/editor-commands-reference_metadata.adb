with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Descriptors; use Editor.Commands.Descriptors;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Workflow_Messages;

with Editor.Commands.Name_Metadata;
with Editor.Localization;



package body Editor.Commands.Reference_Metadata is

   type Command_Reference_Metadata is record
      Summary : Unbounded_String;
      Availability_Summary : Unbounded_String;
      Mutation_Summary : Unbounded_String;
      Filesystem_Effect_Summary : Unbounded_String;
      State_Preservation_Summary : Unbounded_String;
      Non_Goal_Summary : Unbounded_String;
      Family : Command_Family_Id;
      Effect_Classification : Command_Effect_Classification_Id;
   end record;

   Empty_Command_Reference_Metadata : constant Command_Reference_Metadata :=
     (Summary => To_Unbounded_String (""),
      Availability_Summary => To_Unbounded_String (""),
      Mutation_Summary => To_Unbounded_String (""),
      Filesystem_Effect_Summary => To_Unbounded_String (""),
      State_Preservation_Summary => To_Unbounded_String (""),
      Non_Goal_Summary => To_Unbounded_String (""),
      Family => No_Command_Family,
      Effect_Classification => No_Command_Effect);

   function Canonical_Command_Reference_Metadata
     (Id : Command_Id) return Command_Reference_Metadata
   is
   begin
      case Id is
         when Command_Save_File =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.saves_the_active_buffer_to_its_current_associated_file_path")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_associated_buffer_that_can_be_saved")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.updates_the_active_buffer_save_baseline_and_dirty_state_only")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.writes_active_buffer_text_to_the_current_associated_file_pat")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_open_buffer_identity_text_content_selection_clipbo")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_choose_a_new_target_path_or_save_every_buffer")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Writes_Buffer_Text_To_Associated_File);
         when Command_Save_File_As =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.saves_the_active_buffer_to_an_explicit_target_path_and_assoc")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_buffer_and_an_explicit_non_empty_target_p")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.updates_the_active_buffer_association_save_baseline_and_dirt")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.writes_active_buffer_text_to_an_explicit_target_path")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_text_and_current_editor_ui_state_while_changing_as")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_rename_or_move_the_existing_backing_file_infer_a_ta")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Writes_Buffer_Text_To_Explicit_Target_And_Associates);
         when Command_Close_Active_Buffer =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.closes_the_active_buffer_only_when_it_is_safe_under_the_reta")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_buffer_that_may_be_closed_under_the_dirty")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.removes_the_active_buffer_from_the_open_buffer_set_and_may_c")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.performs_no_filesystem_operation")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_unrelated_buffers_and_project_configuration_domain")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_delete_the_associated_file_force_close_dirty_buffer")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Closes_Active_Buffer);
         when Command_Confirm_Close_Save
            | Command_Confirm_Close_Discard
            | Command_Cancel_Close =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.resolves_the_dirty_buffer_close_review_through_an_explicit_u")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_dirty_close_prompt")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.save_and_discard_confirmations_recheck_the_selected_buffer_b")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.save_confirmation_may_write_dirty_file_backed_buffers_discar")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_dirty_text_on_cancel_stale_targets_conflicts_and_s")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_remember_close_requests_store_dirty_text_delete_fil")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Closes_Active_Buffer);
         when Command_Reopen_Closed_Buffer =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.reopens_the_latest_safe_closed_buffer_file_reference_through")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_a_safe_transient_reopen_candidate_for_a_recently_cl")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.uses_the_safe_reopen_candidate_through_normal_open_behavior")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.reads_the_reopen_candidate_through_canonical_file_open_behav")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.uses_normal_open_behavior_and_does_not_restore_command_refer")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_restore_unsaved_closed_buffer_memory_watch_files_re")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Reopens_Safe_File_Reference);
         when Command_Reload_Active_Buffer =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.reloads_the_active_clean_associated_buffer_from_disk_without")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_clean_associated_buffer_dirty_buffers_are")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.replaces_active_clean_buffer_text_and_saved_baseline_from_th")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.reads_the_current_associated_file_path")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_unrelated_buffers_and_current_ui_state_blocked_dir")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_discard_dirty_text_use_revert_for_explicit_discard")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Rereads_Associated_File);
         when Command_Revert_Active_Buffer =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.explicitly_discards_unsaved_changes_in_the_active_dirty_asso")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_dirty_associated_buffer_and_an_explicit_r")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.replaces_dirty_active_buffer_text_with_disk_contents_and_cle")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.reads_the_current_associated_file_path_after_explicit_discar")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_unrelated_buffers_and_current_ui_state_while_inten")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_autosave_create_recovery_snapshots_or_affect_unrela")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Discards_Unsaved_Changes_And_Rereads);
         when Command_File_Conflict_Keep_Buffer
            | Command_File_Conflict_Reload_From_Disk
            | Command_File_Conflict_Overwrite_Disk
            | Command_File_Conflict_Cancel =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.resolves_the_active_file_conflict_prompt_through_an_explicit")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_file_conflict_prompt")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.changes_files_only_after_the_current_prompt_is_confirmed_can")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.may_read_or_write_only_for_explicit_reload_overwrite_conflic")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_dirty_buffer_text_on_cancel_keep_stale_prompt_and")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_store_paths_generated_buffer_names_conflict_details")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Rereads_Associated_File);
         when Command_Rename_Buffer_File =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.renames_the_active_clean_associated_backing_file_to_an_expli")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_clean_associated_buffer_and_a_valid_expli")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.updates_active_buffer_association_only_after_filesystem_rena")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.renames_the_current_associated_backing_file_to_the_explicit")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_active_text_saved_baseline_dirty_state_open_buffer")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_write_buffer_text_overwrite_targets_rename_dirty_bu")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Renames_Associated_File);
         when Command_Delete_Buffer_File =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.deletes_the_active_clean_associated_backing_file_preserves_t")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_clean_associated_buffer_dirty_associated")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.clears_active_buffer_association_only_after_filesystem_delet")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.deletes_the_current_associated_backing_file")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_active_text_and_open_buffer_identity_the_no_associ")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_delete_dirty_buffers_close_the_buffer_move_files_to")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Deletes_Associated_File);
         when Command_Copy_Buffer_File =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.copies_the_active_clean_associated_backing_file_to_an_explic")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_clean_associated_buffer_and_a_valid_expli")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_mutate_association_preserves_active_buffer_associat")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.copies_the_current_associated_backing_file_to_the_explicit_t")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_active_association_text_saved_baseline_dirty_state")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_overwrite_targets_copy_dirty_buffers_adopt_the_targ")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Copies_Associated_File);
         when Command_Move_Buffer_File =>
            return
              (Summary => To_Unbounded_String (
                Localization.Text ("ui.moves_the_active_clean_associated_backing_file_to_an_explici")),
               Availability_Summary => To_Unbounded_String (
                 Localization.Text ("ui.requires_an_active_clean_associated_buffer_and_a_valid_expli")),
               Mutation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.updates_active_buffer_association_only_after_filesystem_move")),
               Filesystem_Effect_Summary => To_Unbounded_String (
                 Localization.Text ("ui.moves_the_current_associated_backing_file_to_the_explicit_ta")),
               State_Preservation_Summary => To_Unbounded_String (
                 Localization.Text ("ui.preserves_active_text_saved_baseline_dirty_state_open_buffer")),
               Non_Goal_Summary => To_Unbounded_String (
                 Localization.Text ("ui.does_not_write_buffer_text_overwrite_targets_move_dirty_buff")),
               Family => File_Lifecycle_Family,
               Effect_Classification => Moves_Associated_File);
         when others =>
            return Empty_Command_Reference_Metadata;
      end case;
   end Canonical_Command_Reference_Metadata;

   function Is_File_Lifecycle_Command
     (Id : Command_Id) return Boolean
   is
   begin
      case Id is
         when Command_Save_File
            | Command_Save_File_As
            | Command_Close_Active_Buffer
            | Command_Confirm_Close_Save
            | Command_Confirm_Close_Discard
            | Command_Cancel_Close
            | Command_Reopen_Closed_Buffer
            | Command_Reload_Active_Buffer
            | Command_Revert_Active_Buffer
            | Command_File_Conflict_Keep_Buffer
            | Command_File_Conflict_Reload_From_Disk
            | Command_File_Conflict_Overwrite_Disk
            | Command_File_Conflict_Cancel
            | Command_Rename_Buffer_File
            | Command_Delete_Buffer_File
            | Command_Copy_Buffer_File
            | Command_Move_Buffer_File =>
            return True;
         when others =>
            return False;
      end case;
   end Is_File_Lifecycle_Command;

   function Reference_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.Summary);
   end Reference_Summary;

   function Reference_Availability_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.Availability_Summary);
   end Reference_Availability_Summary;

   function Reference_Mutation_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.Mutation_Summary);
   end Reference_Mutation_Summary;

   function Reference_Filesystem_Effect_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.Filesystem_Effect_Summary);
   end Reference_Filesystem_Effect_Summary;

   function Reference_State_Preservation_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.State_Preservation_Summary);
   end Reference_State_Preservation_Summary;

   function Reference_Non_Goal_Summary
     (Id : Command_Id) return String
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return To_String (M.Non_Goal_Summary);
   end Reference_Non_Goal_Summary;

   function Reference_Command_Family
     (Id : Command_Id) return Command_Family_Id
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return M.Family;
   end Reference_Command_Family;

   function Reference_Effect_Classification
     (Id : Command_Id) return Command_Effect_Classification_Id
   is
      M : constant Command_Reference_Metadata := Canonical_Command_Reference_Metadata (Id);
   begin
      return M.Effect_Classification;
   end Reference_Effect_Classification;

   type Minimal_Target_Prompt_Metadata is record
      Requires_Explicit_Target : Boolean := False;
      Target_Prompt_Capable    : Boolean := False;
      Target_Prompt_Label      : Unbounded_String := Null_Unbounded_String;
   end record;

   Empty_Target_Prompt_Metadata : constant Minimal_Target_Prompt_Metadata :=
     (Requires_Explicit_Target => False,
      Target_Prompt_Capable    => False,
      Target_Prompt_Label      => Null_Unbounded_String);

   function Canonical_Target_Prompt_Metadata
     (Id : Command_Id) return Minimal_Target_Prompt_Metadata
   is
      function Metadata (Label : String) return Minimal_Target_Prompt_Metadata is
      begin
         return
           (Requires_Explicit_Target => True,
            Target_Prompt_Capable    => True,
            Target_Prompt_Label      => To_Unbounded_String (Label));
      end Metadata;
   begin
      case Id is
         when Command_Save_File_As =>
            return Metadata (Localization.Text ("ui.save_as_target"));
         when Command_Rename_Buffer_File =>
            return Metadata (Localization.Text ("ui.rename_target"));
         when Command_Copy_Buffer_File =>
            return Metadata (Localization.Text ("ui.copy_target"));
         when Command_Move_Buffer_File =>
            return Metadata (Localization.Text ("ui.move_target"));
         when others =>
            return Empty_Target_Prompt_Metadata;
      end case;
   end Canonical_Target_Prompt_Metadata;

   function Command_Requires_Explicit_Target
     (Id : Command_Id) return Boolean
   is
   begin
      return Canonical_Target_Prompt_Metadata (Id).Requires_Explicit_Target;
   end Command_Requires_Explicit_Target;

   function Command_Is_Target_Prompt_Capable
     (Id : Command_Id) return Boolean
   is
   begin
      return Canonical_Target_Prompt_Metadata (Id).Target_Prompt_Capable;
   end Command_Is_Target_Prompt_Capable;

   function Command_Target_Prompt_Label
     (Id : Command_Id) return String
   is
   begin
      return To_String (Canonical_Target_Prompt_Metadata (Id).Target_Prompt_Label);
   end Command_Target_Prompt_Label;

   function Command_Summary
     (Id : Command_Id) return String is (Reference_Summary (Id));

   function Command_Availability_Summary
     (Id : Command_Id) return String is (Reference_Availability_Summary (Id));

   function Command_Mutation_Summary
     (Id : Command_Id) return String is (Reference_Mutation_Summary (Id));

   function Command_Filesystem_Effect_Summary
     (Id : Command_Id) return String is (Reference_Filesystem_Effect_Summary (Id));

   function Command_State_Preservation_Summary
     (Id : Command_Id) return String is (Reference_State_Preservation_Summary (Id));

   function Command_Non_Goal_Summary
     (Id : Command_Id) return String is (Reference_Non_Goal_Summary (Id));

   function Command_Family
     (Id : Command_Id) return Command_Family_Id is (Reference_Command_Family (Id));

   function Command_Effect_Classification
     (Id : Command_Id) return Command_Effect_Classification_Id is
       (Reference_Effect_Classification (Id));

   function Command_Family_Label
     (Family : Command_Family_Id) return String
   is
   begin
      case Family is
         when File_Lifecycle_Family =>
            return Localization.Text ("ui.file_operations");
         when No_Command_Family =>
            return "";
      end case;
   end Command_Family_Label;

   function Command_Effect_Classification_Label
     (Effect : Command_Effect_Classification_Id) return String
   is
   begin
      case Effect is
         when Writes_Buffer_Text_To_Associated_File =>
            return "writes-buffer-text-to-associated-file";
         when Writes_Buffer_Text_To_Explicit_Target_And_Associates =>
            return "writes-buffer-text-to-explicit-target-and-associates";
         when Closes_Active_Buffer =>
            return "closes-active-buffer";
         when Reopens_Safe_File_Reference =>
            return "reopens-safe-file-reference";
         when Rereads_Associated_File =>
            return "rereads-associated-file";
         when Discards_Unsaved_Changes_And_Rereads =>
            return "discards-unsaved-changes-and-rereads";
         when Renames_Associated_File =>
            return "renames-associated-file";
         when Deletes_Associated_File =>
            return "deletes-associated-file";
         when Copies_Associated_File =>
            return "copies-associated-file";
         when Moves_Associated_File =>
            return "moves-associated-file";
         when No_Command_Effect =>
            return "";
      end case;
   end Command_Effect_Classification_Label;

   function File_Lifecycle_Target_Prompt_Metadata_Minimal return Boolean
   is
      Covered : constant array (Positive range 1 .. 10) of Command_Id :=
        (Command_Save_File,
         Command_Save_File_As,
         Command_Close_Active_Buffer,
         Command_Reopen_Closed_Buffer,
         Command_Reload_Active_Buffer,
         Command_Revert_Active_Buffer,
         Command_Rename_Buffer_File,
         Command_Delete_Buffer_File,
         Command_Copy_Buffer_File,
         Command_Move_Buffer_File);

      D : Command_Descriptor;
      M : Minimal_Target_Prompt_Metadata;
      Prompt_Capable_Count : Natural := 0;
   begin
      for Id of Covered loop
         D := Descriptor (Id);
         M := Canonical_Target_Prompt_Metadata (Id);

         if D.Requires_Explicit_Target /= M.Requires_Explicit_Target
           or else D.Target_Prompt_Capable /= M.Target_Prompt_Capable
           or else To_String (D.Target_Prompt_Label) /= To_String (M.Target_Prompt_Label)
           or else D.Requires_Explicit_Target /= Command_Requires_Explicit_Target (Id)
           or else D.Target_Prompt_Capable /= Command_Is_Target_Prompt_Capable (Id)
           or else To_String (D.Target_Prompt_Label) /= Command_Target_Prompt_Label (Id)
         then
            return False;
         end if;

         if M.Target_Prompt_Capable then
            Prompt_Capable_Count := Prompt_Capable_Count + 1;
            if not M.Requires_Explicit_Target
              or else To_String (M.Target_Prompt_Label)'Length = 0
            then
               return False;
            end if;
         elsif M.Requires_Explicit_Target
           or else To_String (M.Target_Prompt_Label)'Length /= 0
         then
            return False;
         end if;
      end loop;

      if Prompt_Capable_Count /= 4 then
         return False;
      end if;

      for Id in Command_Id loop
         M := Canonical_Target_Prompt_Metadata (Id);
         if (Command_Requires_Explicit_Target (Id) /= M.Requires_Explicit_Target)
           or else (Command_Is_Target_Prompt_Capable (Id) /= M.Target_Prompt_Capable)
           or else (Command_Target_Prompt_Label (Id) /= To_String (M.Target_Prompt_Label))
         then
            return False;
         end if;

         if M.Target_Prompt_Capable
           and then not Is_File_Lifecycle_Command (Id)
         then
            return False;
         end if;
      end loop;

      return True;
   end File_Lifecycle_Target_Prompt_Metadata_Minimal;

   function File_Lifecycle_Target_Prompt_Metadata_Canonical_And_Minimal
     return Boolean
   is
   begin
      return File_Lifecycle_Target_Prompt_Metadata_Minimal;
   end File_Lifecycle_Target_Prompt_Metadata_Canonical_And_Minimal;

   function File_Lifecycle_Target_Prompt_Metadata_Frozen return Boolean
   is
      type Expected_Metadata is record
         Id       : Command_Id;
         Name     : Unbounded_String;
         Required : Boolean;
         Capable  : Boolean;
         Label    : Unbounded_String;
      end record;

      Expected : constant array (Positive range 1 .. 14) of Expected_Metadata :=
        ((Command_Save_File, To_Unbounded_String ("file.save"), False, False, Null_Unbounded_String),
         (Command_Save_File_As, To_Unbounded_String ("file.save-as"), True, True, To_Unbounded_String (
           Localization.Text ("ui.save_as_target"))),
         (Command_Close_Active_Buffer, To_Unbounded_String ("file.close-buffer"), False, False, Null_Unbounded_String),
         (Command_Reopen_Closed_Buffer, To_Unbounded_String ("file.reopen-closed-buffer"), False, False,
          Null_Unbounded_String),
         (Command_Reload_Active_Buffer, To_Unbounded_String ("file.reload-buffer"), False, False,
          Null_Unbounded_String),
         (Command_Revert_Active_Buffer, To_Unbounded_String ("file.revert-buffer"), False, False,
          Null_Unbounded_String),
         (Command_File_Conflict_Keep_Buffer, To_Unbounded_String ("file-conflict.keep-buffer"), False, False,
          Null_Unbounded_String),
         (Command_File_Conflict_Reload_From_Disk, To_Unbounded_String ("file-conflict.reload-from-disk"), False, False,
          Null_Unbounded_String),
         (Command_File_Conflict_Overwrite_Disk, To_Unbounded_String ("file-conflict.overwrite-disk"), False, False,
          Null_Unbounded_String),
         (Command_File_Conflict_Cancel, To_Unbounded_String ("file-conflict.cancel"), False, False,
          Null_Unbounded_String),
         (Command_Rename_Buffer_File, To_Unbounded_String ("file.rename-buffer-file"), True, True, To_Unbounded_String (
           Localization.Text ("ui.rename_target"))),
         (Command_Delete_Buffer_File, To_Unbounded_String ("file.delete-buffer-file"), False, False,
          Null_Unbounded_String),
         (Command_Copy_Buffer_File, To_Unbounded_String ("file.copy-buffer-file"), True, True, To_Unbounded_String (
           Localization.Text ("ui.copy_target"))),
         (Command_Move_Buffer_File, To_Unbounded_String ("file.move-buffer-file"), True, True, To_Unbounded_String (
           Localization.Text ("ui.move_target"))));

      Prompt_Capable_Count : Natural := 0;
      Required_Count       : Natural := 0;

      function Prompted_Name_Absent (Name : String) return Boolean
      is
         Found : Boolean := False;
         Id    : Command_Id := No_Command;
      begin
         Id := Name_Metadata.Command_Id_From_Stable_Name (Name, Found);
         return (not Found) and then Id = No_Command;
      end Prompted_Name_Absent;
   begin
      if not File_Lifecycle_Target_Prompt_Metadata_Canonical_And_Minimal then
         return False;
      end if;

      for E of Expected loop
         declare
            D : constant Command_Descriptor := Descriptor (E.Id);
         begin
            if D.Id /= E.Id
              or else Name_Metadata.Stable_Command_Name (E.Id) /= To_String (E.Name)
              or else D.Requires_Explicit_Target /= E.Required
              or else D.Target_Prompt_Capable /= E.Capable
              or else To_String (D.Target_Prompt_Label) /= To_String (E.Label)
              or else Command_Requires_Explicit_Target (E.Id) /= E.Required
              or else Command_Is_Target_Prompt_Capable (E.Id) /= E.Capable
              or else Command_Target_Prompt_Label (E.Id) /= To_String (E.Label)
            then
               return False;
            end if;

            if E.Required then
               Required_Count := Required_Count + 1;
            end if;
            if E.Capable then
               Prompt_Capable_Count := Prompt_Capable_Count + 1;
               if To_String (E.Label)'Length = 0 then
                  return False;
               end if;
            elsif To_String (E.Label)'Length /= 0 then
               return False;
            end if;
         end;
      end loop;

      if Required_Count /= 4 or else Prompt_Capable_Count /= 4 then
         return False;
      end if;

      for Id in Command_Id loop
         if Command_Is_Target_Prompt_Capable (Id)
           and then Id not in Command_Save_File_As
                        | Command_Rename_Buffer_File
                        | Command_Copy_Buffer_File
                        | Command_Move_Buffer_File
         then
            return False;
         end if;

         if Command_Requires_Explicit_Target (Id)
           and then not Command_Is_Target_Prompt_Capable (Id)
         then
            return False;
         end if;

         if (not Command_Is_Target_Prompt_Capable (Id))
           and then Command_Target_Prompt_Label (Id)'Length /= 0
         then
            return False;
         end if;
      end loop;

      return Prompted_Name_Absent ("file.save-as-prompt")
        and then Prompted_Name_Absent ("file.prompt-save-as")
        and then Prompted_Name_Absent ("file.rename-buffer-file-prompt")
        and then Prompted_Name_Absent ("file.copy-buffer-file-prompt")
        and then Prompted_Name_Absent ("file.move-buffer-file-prompt")
        and then Prompted_Name_Absent ("file.save-as-with-target-prompt")
        and then Prompted_Name_Absent ("file.rename-with-target-prompt")
        and then Prompted_Name_Absent ("file.copy-with-target-prompt")
        and then Prompted_Name_Absent ("file.move-with-target-prompt")
        and then Prompted_Name_Absent ("prompt.file.save-as")
        and then Prompted_Name_Absent ("prompt.file.rename-buffer-file")
        and then Prompted_Name_Absent ("prompt.file.copy-buffer-file")
        and then Prompted_Name_Absent ("prompt.file.move-buffer-file")
        and then Prompted_Name_Absent ("leg" & "acy.file-target-prompt");
   end File_Lifecycle_Target_Prompt_Metadata_Frozen;

end Editor.Commands.Reference_Metadata;
