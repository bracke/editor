with Ada.Text_IO;

with Editor.Localization;

package body Editor_Cli is

   package L renames Editor.Localization;

   LF : constant Character := ASCII.LF;

   --  The options for checking the program, which only its own checks use: a
   --  synopsis of identifiers, shown under a translated heading.
   Check_Options : constant String :=
     "  [--runtime-smoke] [--runtime-smoke-frames=N] [--runtime-smoke-resize]" & LF
     & "  [--runtime-smoke-resize-count=N] [--runtime-smoke-zero-framebuffer]" & LF
     & "  [--runtime-smoke-visual-contract] [--runtime-smoke-visual-min-rects=N]" & LF
     & "  [--runtime-smoke-visual-min-glyphs=N] [--runtime-smoke-atlas-min-nonzero=N]" & LF
     & "  [--runtime-smoke-max-seconds=N] [--runtime-check-shaders]";

   function Help_Text (Locale : String := "") return String is
     (L.Text ("cli.help.usage", Locale) & LF
      & L.Text ("cli.help.summary", Locale) & LF
      & L.Text ("cli.help.project", Locale) & LF
      & LF
      & L.Text ("cli.help.options", Locale) & LF
      & "  --project PROJECT_PATH, --project=PROJECT_PATH" & LF
      & "      " & L.Text ("cli.help.option.project", Locale) & LF
      & "  --version" & LF
      & "      " & L.Text ("cli.help.option.version", Locale) & LF
      & "  --help, -h" & LF
      & "      " & L.Text ("cli.help.option.help", Locale) & LF
      & LF
      & L.Text ("cli.help.checks", Locale) & LF
      & Check_Options);

   procedure Print_Help (To_Standard_Error : Interfaces.C.int) is
      use type Interfaces.C.int;
   begin
      if To_Standard_Error /= 0 then
         Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, Help_Text);
      else
         Ada.Text_IO.Put_Line (Help_Text);
      end if;
   end Print_Help;

   procedure Print_Argument_Error
     (Kind  : Interfaces.C.int;
      Value : Interfaces.C.Strings.chars_ptr)
   is
      use type Interfaces.C.Strings.chars_ptr;
      Item : constant String :=
        (if Value = Interfaces.C.Strings.Null_Ptr then "" else Interfaces.C.Strings.Value (Value));
      Key  : constant String :=
        (case Kind is
            when 1 => "cli.error.missing_value",
            when 2 => "cli.error.project_twice",
            when 3 => "cli.error.invalid_value",
            when others => "cli.error.unknown_argument");
   begin
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, L.Text (Key, "argument", Item));
   end Print_Argument_Error;

end Editor_Cli;
