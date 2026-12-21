with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Unbounded;

package body Editor.Font_Config is

   Candidates : constant array (Positive range <>) of access constant String :=
     [--  Linux
      new String'("/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"),
      new String'("/usr/share/fonts/truetype/noto/NotoSansMono-Regular.ttf"),
      new String'("/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf"),
      new String'("/usr/share/fonts/TTF/DejaVuSansMono.ttf"),
      --  macOS
      new String'("/System/Library/Fonts/Menlo.ttc"),
      new String'("/System/Library/Fonts/Monaco.ttf"),
      --  Windows
      new String'("C:\Windows\Fonts\consola.ttf"),
      new String'("C:\Windows\Fonts\cour.ttf")];

   Emoji_Candidates : constant array (Positive range <>) of access constant String :=
     [new String'("/usr/share/fonts/truetype/twemoji/TwemojiMozilla.ttf"),
      new String'("/usr/share/fonts/TTF/TwemojiMozilla.ttf"),
      new String'("C:\Windows\Fonts\seguiemj.ttf")];

   function Exists (Path : String) return Boolean is
   begin
      return Ada.Directories.Exists (Path);
   exception
      when others =>
         --  A path this host cannot even represent does not exist; it does not raise.
         return False;
   end Exists;

   function Emoji_Font_Path return String is
   begin
      for Candidate of Emoji_Candidates loop
         if Exists (Candidate.all) then
            return Candidate.all;
         end if;
      end loop;

      --  A font the user installed for themselves, which is where one lands on
      --  a machine without root.
      if Ada.Environment_Variables.Exists ("HOME") then
         declare
            Own : constant String :=
              Ada.Environment_Variables.Value ("HOME")
              & "/.local/share/fonts/TwemojiMozilla.ttf";
         begin
            if Exists (Own) then
               return Own;
            end if;
         end;
      end if;

      return "";
   end Emoji_Font_Path;

   use Ada.Strings.Unbounded;

   protected Choice is
      procedure Set (Path : String);
      function Get return String;
      procedure Families (List : out Guikit.Fonts.Font_Family_Vectors.Vector; Known : out Boolean);
      procedure Keep_Families (List : Guikit.Fonts.Font_Family_Vectors.Vector);
   private
      Chosen       : Unbounded_String;
      Usable       : Boolean := False;
      Listed       : Guikit.Fonts.Font_Family_Vectors.Vector;
      Listed_Known : Boolean := False;
   end Choice;

   protected body Choice is
      procedure Set (Path : String) is
      begin
         if Path /= To_String (Chosen) or else (Path /= "" and then not Usable) then
            Chosen := To_Unbounded_String (Path);
            Usable := Path /= "" and then Guikit.Fonts.Is_Loadable_Font (Path);
         end if;
      end Set;

      function Get return String is (if Usable then To_String (Chosen) else "");

      procedure Families (List : out Guikit.Fonts.Font_Family_Vectors.Vector; Known : out Boolean) is
      begin
         List := Listed;
         Known := Listed_Known;
      end Families;

      procedure Keep_Families (List : Guikit.Fonts.Font_Family_Vectors.Vector) is
      begin
         Listed := List;
         Listed_Known := True;
      end Keep_Families;
   end Choice;

   procedure Set_Chosen (Path : String) is
   begin
      Choice.Set (Path);
   end Set_Chosen;

   function Monospace_Families return Guikit.Fonts.Font_Family_Vectors.Vector is
      List  : Guikit.Fonts.Font_Family_Vectors.Vector;
      Known : Boolean;
   begin
      Choice.Families (List, Known);
      if not Known then
         List := Guikit.Fonts.Monospace_Families;
         Choice.Keep_Families (List);
      end if;
      return List;
   end Monospace_Families;

   function Font_Name (Path : String; Automatic : String) return String is
   begin
      if Path = "" then
         return Automatic;
      end if;
      for Family of Monospace_Families loop
         if To_String (Family.Path) = Path then
            return To_String (Family.Name);
         end if;
      end loop;
      for Index in reverse Path'Range loop
         if Path (Index) in '/' | '\' then
            return Path (Index + 1 .. Path'Last);
         end if;
      end loop;
      return Path;
   end Font_Name;

   function Font_Path return String is
      Override : constant String :=
        (if Ada.Environment_Variables.Exists ("EDITOR_FONT_PATH")
         then Ada.Environment_Variables.Value ("EDITOR_FONT_PATH")
         else "");
      Chosen : constant String := Choice.Get;
   begin
      if Override /= "" and then Exists (Override) then
         return Override;
      end if;

      if Chosen /= "" then
         return Chosen;
      end if;

      for Candidate of Candidates loop
         if Exists (Candidate.all) then
            return Candidate.all;
         end if;
      end loop;

      --  Nothing found. Answer with the first candidate rather than an empty string, so
      --  the failure surfaces as "this font would not load" naming a path, rather than
      --  as an empty path that says nothing.
      return Candidates (Candidates'First).all;
   end Font_Path;

end Editor.Font_Config;
