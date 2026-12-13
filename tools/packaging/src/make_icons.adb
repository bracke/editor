with Ada.Text_IO;

with Editor_Icons;

--  Draw the editor's icon into the .ico and .icns committed beside it. Run from the
--  repository root after changing the drawing; icons_check (and so tools/release_check)
--  fails while they differ from what it gives.
procedure Make_Icons is
begin
   Editor_Icons.Write (Editor_Icons.Windows_File, Editor_Icons.Windows_Icon ("."));
   Ada.Text_IO.Put_Line ("wrote " & Editor_Icons.Windows_File);
   Editor_Icons.Write (Editor_Icons.Mac_File, Editor_Icons.Mac_Icon ("."));
   Ada.Text_IO.Put_Line ("wrote " & Editor_Icons.Mac_File);
end Make_Icons;
