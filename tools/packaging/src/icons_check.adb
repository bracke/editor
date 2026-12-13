with Ada.Command_Line;
with Ada.Directories;
with Ada.Text_IO;

with Imagelib;

with Editor_Icons;

--  The icons the packages ship must be what the drawing gives: an edit to the SVG
--  without make_icons would ship the old picture on Windows and macOS only.
--
--    icons_check [ROOT]
--
--  ROOT is the repository's root, "." when omitted. Exits non-zero, naming each icon
--  that differs, when the drawing or an icon is missing or out of date.
procedure Icons_Check is
   use type Imagelib.Byte_Array;

   Root   : constant String := (if Ada.Command_Line.Argument_Count >= 1 then Ada.Command_Line.Argument (1) else ".");
   Errors : Natural := 0;

   procedure Compare (File : String; Expected : Imagelib.Byte_Array) is
   begin
      if Editor_Icons.Read (Root & "/" & File) /= Expected then
         Ada.Text_IO.Put_Line
           (Ada.Text_IO.Standard_Error,
            "icons_check: " & File & " is not what " & Editor_Icons.Drawing
            & " gives; run tools/packaging/bin/make_icons from the repository root");
         Errors := Errors + 1;
      end if;
   end Compare;

begin
   if not Ada.Directories.Exists (Root & "/" & Editor_Icons.Drawing) then
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "icons_check: missing " & Editor_Icons.Drawing);
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   Compare (Editor_Icons.Windows_File, Editor_Icons.Windows_Icon (Root));
   Compare (Editor_Icons.Mac_File, Editor_Icons.Mac_Icon (Root));

   if Errors > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   else
      Ada.Text_IO.Put_Line ("icons_check: the .ico and .icns are what the drawing gives");
   end if;
end Icons_Check;
