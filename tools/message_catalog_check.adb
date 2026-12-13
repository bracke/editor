with Ada.Command_Line;
with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor_Tool_Common; use Editor_Tool_Common;
with GNAT.OS_Lib;

--  The interface text's catalogues, checked the way archive's check_all checks
--  its own: share/editor.catalog is the English base, and every
--  share/locales/editor-<locale>.catalog holds only <locale>.key lines whose
--  keys the base has, none twice; the fifteen languages files and archive
--  translate in full hold every message. messages' own checker
--  (../messages/tools/catalog_check, built here with alr) then reads the base
--  ("Editor" is the program's name and stays as written) and checks each
--  shard's {arguments} against it. Run from the repository root; CI runs the
--  same checker over the same files.
procedure Message_Catalog_Check is
   Tool       : constant String := "message_catalog_check";
   Base_Path  : constant String := "share/editor.catalog";
   Locale_Dir : constant String := "share/locales";
   Translated : constant array (1 .. 15) of String (1 .. 2) :=
     ["da", "de", "nl", "fi", "fr", "it", "nb", "sv", "es", "pt", "he", "yi", "ar", "fa", "ur"];
   Failures   : Natural := 0;

   procedure Problem (Message : String) is
   begin
      Info (Tool, Message);
      Failures := Failures + 1;
   end Problem;

   function Read (Path : String) return String is
      Truncated : Boolean;
      Text      : constant String := Read_Text_Bounded (Path, 64 * 1024 * 1024, Truncated);
   begin
      if Truncated then
         Problem (Path & ": too large to read");
      end if;
      return Text;
   end Read;

   function Contains (Text, Pattern : String) return Boolean is
     (Ada.Strings.Fixed.Index (Text, Pattern) > 0);

   Base : constant String := Read (Base_Path);

   --  How many messages the base holds: its "en." lines.
   function Base_Key_Count return Natural is
      Count : Natural := 0;
   begin
      for Index in Base'First .. Base'Last - 2 loop
         if (Index = Base'First or else Base (Index - 1) = ASCII.LF) and then Base (Index .. Index + 2) = "en." then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Base_Key_Count;

   Checker_Dir : constant String := Ada.Directories.Full_Name ("../messages/tools/catalog_check");
   Checker     : constant String := Checker_Dir & "/bin/catalog_check";
   Root        : constant String := Ada.Directories.Current_Directory;

   --  Run messages' catalog_check; its report is shown only when it objects.
   procedure Run_Checker (Label : String; Args : GNAT.OS_Lib.Argument_List) is
      Result : constant Captured_Command_Output :=
        Run_Capture_Bounded (Checker, Args, Root & "/tools/obj/message_catalog_check.out");
   begin
      if Result.Exit_Code /= 0 then
         Problem (Label & ": catalog_check failed:" & ASCII.LF & Output_Text (Result));
      end if;
   end Run_Checker;

   procedure Check_Shard (Path : String) is
      Simple  : constant String := Ada.Directories.Simple_Name (Path);
      Content : constant String := Read (Path);
      Prefix  : constant String :=
        (if Simple'Length > 15 and then Simple (Simple'First .. Simple'First + 6) = "editor-"
         then Simple (Simple'First + 7 .. Simple'Last - 8) else "");
      Seen    : Unbounded_String := To_Unbounded_String (String'[1 => ASCII.LF]);
      Count   : Natural := 0;
      First   : Positive := Content'First;
   begin
      if Prefix = "" or else Simple (Simple'Last - 7 .. Simple'Last) /= ".catalog" then
         Problem (Path & ": a locale catalogue is named editor-<locale>.catalog");
         return;
      end if;
      for Index in Content'Range loop
         if Content (Index) = ASCII.LF then
            declare
               Line   : constant String := Content (First .. Index - 1);
               Equals : constant Natural := Ada.Strings.Fixed.Index (Line, " = ");
            begin
               First := Index + 1;
               if Line = "" then
                  null;
               elsif Equals = 0
                 or else Line'Length <= Prefix'Length + 1
                 or else Line (Line'First .. Line'First + Prefix'Length) /= Prefix & "."
               then
                  Problem (Path & ": not a """ & Prefix & ".key = value"" line: " & Line);
               else
                  declare
                     Key : constant String := Line (Line'First + Prefix'Length + 1 .. Equals - 1);
                  begin
                     if not Contains (Base, ASCII.LF & "en." & Key & " = ") then
                        Problem (Path & ": " & Key & " is not a key of " & Base_Path);
                     elsif Contains (To_String (Seen), ASCII.LF & Key & ASCII.LF) then
                        Problem (Path & ": " & Key & " is given twice");
                     end if;
                     Append (Seen, Key & ASCII.LF);
                     Count := Count + 1;
                  end;
               end if;
            end;
         end if;
      end loop;
      for Language of Translated loop
         if Prefix = Language and then Count /= Base_Key_Count then
            Problem (Path & ":" & Natural'Image (Count) & " messages of" & Natural'Image (Base_Key_Count));
         end if;
      end loop;
      Run_Checker
        (Simple,
         [new String'(Path), new String'("--base=" & Root & "/" & Base_Path), new String'("--arguments-only")]);
   end Check_Shard;

   Shards : Natural := 0;
begin
   Require_File (Tool, Base_Path);
   Require_Dir (Tool, Locale_Dir);
   Require_Dir (Tool, Checker_Dir);

   Info (Tool, "building messages' catalog_check");
   Ada.Directories.Set_Directory (Checker_Dir);
   if Run2 ("alr", "--non-interactive", "build") /= 0 then
      Ada.Directories.Set_Directory (Root);
      Fail (Tool, "could not build " & Checker_Dir);
   end if;
   Ada.Directories.Set_Directory (Root);

   Run_Checker (Base_Path, [new String'(Root & "/" & Base_Path), new String'("--verbatim=Editor")]);

   declare
      Search : Ada.Directories.Search_Type;
      Item   : Ada.Directories.Directory_Entry_Type;
   begin
      Ada.Directories.Start_Search
        (Search, Locale_Dir, "*.catalog", [Ada.Directories.Ordinary_File => True, others => False]);
      while Ada.Directories.More_Entries (Search) loop
         Ada.Directories.Get_Next_Entry (Search, Item);
         Check_Shard (Ada.Directories.Full_Name (Item));
         Shards := Shards + 1;
      end loop;
      Ada.Directories.End_Search (Search);
   end;

   --  Fewer than this and the date-name catalogues are no longer all there.
   if Shards < 200 then
      Problem (Locale_Dir & " holds" & Natural'Image (Shards) & " catalogues; at least 200 expected");
   end if;
   for Language of Translated loop
      if not Ada.Directories.Exists (Locale_Dir & "/editor-" & Language & ".catalog") then
         Problem (Locale_Dir & "/editor-" & Language & ".catalog: a translated language is missing");
      end if;
   end loop;

   if Failures > 0 then
      Info (Tool, "failed:" & Natural'Image (Failures) & " problem(s)");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   else
      Info (Tool, "ok:" & Natural'Image (Shards) & " locale catalogues and the base");
   end if;
exception
   when Program_Error =>
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Message_Catalog_Check;
