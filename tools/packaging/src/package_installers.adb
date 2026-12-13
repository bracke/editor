with Ada.Command_Line;
with Ada.Directories;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with GNAT.OS_Lib;

with Project_Tools.Files;
with Project_Tools.Packaging;
with Project_Tools.Processes;

--  The editor's installers, built from the staged tree its archive is made from
--  (bin/editor, share/, README.md, INSTALL.md):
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
--  One difference on Linux. Project_Tools.Packaging.Build_Linux_Packages links
--  /usr/bin/PROGRAM to the program, and /usr/bin/editor is not free: on Debian and
--  Ubuntu it is the `editor` alternative (update-alternatives; nano, vim...) that
--  sensible-editor, crontab -e and others start. A package shipping that path would
--  silently replace the alternative, and take it away again on removal. So the Linux
--  packages are built here from Project_Tools.Packaging's public parts -- the same nfpm
--  configuration without that one link -- and the editor stays in /opt/editor/bin, which
--  the menu entry starts. When Project_Tools.Packaging can leave a program off PATH, this
--  goes back to Build_Linux_Packages.
procedure Package_Installers is

   use Ada.Strings.Unbounded;

   package Packaging renames Project_Tools.Packaging;
   package Processes renames Project_Tools.Processes;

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

   function Full (Path : String) return String is
      Name : constant String := Ada.Directories.Full_Name (Path);
   begin
      return (if Name'Length > 1 and then Name (Name'Last) = '/' then Name (Name'First .. Name'Last - 1) else Name);
   end Full;

   --  The command Name from PATH.
   function Command (Name : String) return String is
      Path : constant String := Processes.Locate_Command (Name);
   begin
      if Path = "" then
         raise Packaging.Packaging_Error with Name & " was not found on PATH";
      end if;
      return Path;
   end Command;

   --  What the command Name prints, run in Dir.
   function Output_Of (Name : String; Args : Processes.Argument_Items; Dir : String := ".") return String is
      Output : Unbounded_String;
      Status : constant Integer :=
        Processes.Run_Status (Name, Dir, Command (Name), Processes.Arguments (Args), Output, Quiet => True);
   begin
      if Status /= 0 then
         raise Packaging.Packaging_Error with Name & " failed (exit status" & Status'Image & ")";
      end if;
      return To_String (Output);
   end Output_Of;

   --  Configuration without the entry linking /usr/bin/PROGRAM to the program.
   function Without_Path_Link (Configuration : String; Program : String) return String is
      Link : constant String :=
        "  - src: ""/opt/" & Program & "/bin/" & Program & """" & LF
        & "    dst: ""/usr/bin/" & Program & """" & LF
        & "    type: symlink" & LF;
      At_Link : constant Natural := Ada.Strings.Fixed.Index (Configuration, Link);
   begin
      if At_Link = 0 then
         raise Packaging.Packaging_Error
           with "the nfpm configuration has no /usr/bin/" & Program & " link to leave out";
      end if;
      return Configuration (Configuration'First .. At_Link - 1)
        & Configuration (At_Link + Link'Length .. Configuration'Last);
   end Without_Path_Link;

   --  Build_Linux_Packages, without /usr/bin/PROGRAM (see above).
   procedure Build_Linux_Packages
     (App            : Packaging.Application;
      Staged         : String;
      Version        : String;
      Output_Dir     : String;
      Extras         : Packaging.Extra_Files;
      Deb_Recommends : Packaging.Dependency_List)
   is
      Program : constant String := To_String (App.Program);
      Root    : constant String := Full (Staged);
      Binary  : constant String := Root & "/bin/" & Program;
      Work    : constant String :=
        Project_Tools.Files.Temp_Dir & "/editor-package-installers-"
        & Ada.Strings.Fixed.Trim
            (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)), Ada.Strings.Both);
   begin
      Project_Tools.Files.Delete_Tree (Work);
      --  dpkg-shlibdeps reads a debian/control, and resolves the program's RPATH when it
      --  is given a copy inside a package build tree (the DEBIAN folder).
      Ada.Directories.Create_Path (Work & "/shlibs/debian");
      Ada.Directories.Create_Path (Work & "/shlibs/tree/DEBIAN");
      Ada.Directories.Create_Path (Work & "/shlibs/tree/bin");
      Ada.Directories.Copy_File (Binary, Work & "/shlibs/tree/bin/" & Program);
      Project_Tools.Files.Write_Text_File
        (Work & "/shlibs/debian/control",
         "Source: " & Program & LF & LF & "Package: " & Program & LF & "Architecture: any" & LF);
      declare
         Deb_Depends : constant Packaging.Dependency_List :=
           Packaging.Shared_Library_Dependencies
             (Output_Of ("dpkg-shlibdeps", [+"-O", +"--warnings=0", +("-etree/bin/" & Program)], Work & "/shlibs"));
         Rpm_Depends : constant Packaging.Dependency_List :=
           Packaging.Needed_Libraries (Output_Of ("objdump", [+"-p", +Binary]));
         Configuration : constant String := Work & "/nfpm.yaml";
         Target        : constant String := Full (Output_Dir) & "/" & Program & "-" & Version & "-linux-x86_64";
      begin
         if Deb_Depends'Length = 0 then
            raise Packaging.Packaging_Error with "dpkg-shlibdeps named no dependency for " & Program;
         end if;
         Project_Tools.Files.Write_Text_File
           (Configuration,
            Without_Path_Link
              (Packaging.Nfpm_Configuration
                 (App, Version, Root, Project_Tools.Files.List_Tree (Root), Extras,
                  Deb_Depends, Deb_Recommends, Rpm_Depends, Packaging.No_Dependencies),
               Program));
         Ada.Directories.Create_Path (Output_Dir);
         for Format of Processes.Argument_Items'[+"deb", +"rpm"] loop
            declare
               Ignored : constant String :=
                 Output_Of ("nfpm", [+"package", +"--config", +Configuration, +"--packager", Format,
                                     +"--target", +(Target & "." & To_String (Format))]);
               pragma Unreferenced (Ignored);
            begin
               Ada.Text_IO.Put_Line ("wrote " & Target & "." & To_String (Format));
            end;
         end loop;
      end;
      Project_Tools.Files.Delete_Tree (Work);
   exception
      when others =>
         Project_Tools.Files.Delete_Tree (Work);
         raise;
   end Build_Linux_Packages;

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
         Build_Linux_Packages
           (App, Staged, Version, Output,
            Extras         =>
              [(Source      => +"packaging/linux/editor.desktop",
                Destination => +"/usr/share/applications/editor.desktop"),
               (Source      => +"share/icons/hicolor/scalable/apps/editor.svg",
                Destination => +"/usr/share/icons/hicolor/scalable/apps/editor.svg")],
            Deb_Recommends => [1 => +"fonts-dejavu-core | fonts-noto-core | fonts-liberation"]);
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
