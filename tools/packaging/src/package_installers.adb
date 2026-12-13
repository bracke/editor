with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Project_Tools.Files;
with Project_Tools.Packaging;

--  The editor's installers, built from the staged tree its archive is made from
--  (bin/editor, share/, README.md, INSTALL.md). share/ goes in whole: the shaders and
--  icons, and the interface text -- editor.catalog, the locale shards in share/locales
--  and the i18n data in share/i18n, which the program finds at bin/../share:
--
--    package_installers linux   STAGED VERSION OUT
--    package_installers macos   STAGED VERSION OUT PLATFORM
--    package_installers windows STAGED VERSION OUT PLATFORM
--
--  writing editor-VERSION-linux-x86_64.deb and .rpm, the .dmg, or
--  editor-VERSION-PLATFORM-setup.exe to OUT. Run it from the repository root: it reads
--  alire.toml and packaging/. The mechanics are Project_Tools.Packaging's; what is here
--  is what the editor's packages say about it.
--
--  One difference on Linux: /usr/bin/editor is not free. On Debian and Ubuntu it is
--  the `editor` alternative (update-alternatives; nano, vim...) that sensible-editor,
--  crontab -e and others start, and a package shipping that path would silently
--  replace it, and take it away again on removal. So the Linux packages leave the
--  program off PATH (On_Path => False): it stays in /opt/editor/bin, which the menu
--  entry starts. And the Linux package is called bracke-editor: "editor" is a virtual
--  package on Debian (nano, vim... provide it), which a real package of that name would
--  answer for. The program, /opt/editor and the other systems' installers stay "editor".
procedure Package_Installers is

   use Ada.Strings.Unbounded;

   package Packaging renames Project_Tools.Packaging;

   function "+" (Item : String) return Unbounded_String renames To_Unbounded_String;

   LF : constant Character := ASCII.LF;

   procedure Usage is
   begin
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error,
         "usage: package_installers linux STAGED VERSION OUT" & LF
         & "       package_installers macos|windows STAGED VERSION OUT PLATFORM");
      Ada.Command_Line.Set_Exit_Status (2);
   end Usage;

   function Argument (Number : Positive) return String is (Ada.Command_Line.Argument (Number));

begin
   if Ada.Command_Line.Argument_Count < 4 then
      Usage;
      return;
   end if;

   declare
      Manifest : constant String := Project_Tools.Files.Read_Raw_File ("alire.toml");
      App      : constant Packaging.Application :=
        (Program      => +"editor",
         Display_Name => +"Editor",
         Identifier   => +"dk.bracke.editor",
         Summary      => +"Keyboard-driven text and Ada source editor",
         Description  =>
           +("A text editor for project folders, drawn with Vulkan: a file tree, Quick" & LF
             & "Open, a command palette, project search, syntax colouring, Ada language" & LF
             & "intelligence, and builds with their diagnostics in a Problems panel."),
         Maintainer   => +Packaging.Manifest_Value (Manifest, "maintainers"),
         Homepage     => +Packaging.Manifest_Value (Manifest, "website"),
         License      => +Packaging.Manifest_Value (Manifest, "licenses"),
         Deb_Section  => +"editors",
         Mac_Category => +"public.app-category.developer-tools",
         Mac_Icon     => +"packaging/macos/editor.icns");
      Format  : constant String := Argument (1);
      Staged  : constant String := Argument (2);
      Version : constant String := Argument (3);
      Output  : constant String := Argument (4);
   begin
      if Format = "linux" and then Ada.Command_Line.Argument_Count = 4 then
         Packaging.Build_Linux_Packages
           (App, Staged, Version, Output,
            Extras         =>
              [(Source      => +"packaging/linux/editor.desktop",
                Destination => +"/usr/share/applications/editor.desktop"),
               (Source      => +"share/icons/hicolor/scalable/apps/editor.svg",
                Destination => +"/usr/share/icons/hicolor/scalable/apps/editor.svg")],
            Deb_Recommends => [1 => +"fonts-dejavu-core | fonts-noto-core | fonts-liberation"],
            On_Path        => False,
            Package_Name   => "bracke-editor");
      elsif Format = "macos" and then Ada.Command_Line.Argument_Count = 5 then
         Packaging.Build_Mac_Disk_Image (App, Staged, Version, Output, Platform => Argument (5));
      elsif Format = "windows" and then Ada.Command_Line.Argument_Count = 5 then
         Packaging.Build_Windows_Installer
           (Script      => "packaging/windows/editor.iss",
            Staged      => Staged,
            Version     => Version,
            Output_Dir  => Output,
            Output_Name => "editor-" & Version & "-" & Argument (5) & "-setup");
      else
         Usage;
      end if;
   end;
exception
   when Error : Packaging.Packaging_Error =>
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error, "package_installers: " & Ada.Exceptions.Exception_Message (Error));
      Ada.Command_Line.Set_Exit_Status (1);
end Package_Installers;
