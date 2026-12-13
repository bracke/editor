with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Guikit.Display_Text;
with Hostkit.Fs;
with Hostkit.Resources;
with Editor.Localization;

package body Editor.Localization is

   package String_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => String,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   --  One caller at a time in guikit's localization, whose caches are not
   --  made for two tasks.
   protected Gate is
      entry Seize;
      procedure Release;
   private
      Held : Boolean := False;
   end Gate;

   protected body Gate is
      entry Seize when not Held is
      begin
         Held := True;
      end Seize;

      procedure Release is
      begin
         Held := False;
      end Release;
   end Gate;

   --  English_Of's table: the locale it was made for, and each message
   --  without values as that locale renders it, mapped to its English.
   English_Locale : Ada.Strings.Unbounded.Unbounded_String;
   English_Table  : String_Maps.Map;

   function Effective (Locale : String) return String is
     (if Locale = "" then System_Locale else Normalize_Locale (Locale));

   function Is_English (Tag : String) return Boolean is
     (Language_Of (Tag) = "en");

   --  Messages with values the editor made in another language than
   --  English, mapped to the same message in English, for English_Of: the
   --  latest ones, as many as a session shows at once and more.
   Max_Produced : constant := 4_096;
   Produced     : String_Maps.Map;

   --  Remember Shown as the rendering of Key with Arguments, when Locale is
   --  not English. Called holding Gate.
   procedure Remember
     (Shown     : String;
      Key       : String;
      Arguments : Argument_List;
      Locale    : String) is
   begin
      if Is_English (Effective (Locale)) or else Shown = Key then
         return;
      end if;
      if Natural (Produced.Length) >= Max_Produced then
         Produced.Clear;
      end if;
      Produced.Include (Shown, Guikit.Localization.Text (Key, Arguments, "en"));
   end Remember;

   function Text (Key : String; Locale : String := "") return String is
   begin
      Gate.Seize;
      declare
         Result : constant String := Guikit.Localization.Text (Key, Locale);
      begin
         Gate.Release;
         return Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Text;

   function Text
     (Key       : String;
      Arguments : Argument_List;
      Locale    : String := "")
      return String is
   begin
      Gate.Seize;
      declare
         Result : constant String := Guikit.Localization.Text (Key, Arguments, Locale);
      begin
         Remember (Result, Key, Arguments, Locale);
         Gate.Release;
         return Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Text;

   function Text
     (Key    : String;
      Name   : String;
      Value  : String;
      Locale : String := "")
      return String is
   begin
      Gate.Seize;
      declare
         Result : constant String := Guikit.Localization.Text (Key, Name, Value, Locale);
      begin
         Remember (Result, Key, [Argument_Of (Name, Value)], Locale);
         Gate.Release;
         return Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Text;

   function Label_Value
     (Label  : String;
      Value  : String;
      Locale : String := "")
      return String is
   begin
      Gate.Seize;
      declare
         Result : constant String := Guikit.Localization.Label_Value (Label, Value, Locale);
      begin
         Gate.Release;
         return Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Label_Value;

   function Count_Text
     (Key    : String;
      Count  : Natural;
      Locale : String := "")
      return String is
   begin
      Gate.Seize;
      declare
         Result : constant String := Guikit.Localization.Count_Text (Key, Count, Locale);
      begin
         Gate.Release;
         return Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Count_Text;

   function Number (Value : Long_Long_Integer; Locale : String := "") return String is
      Magnitude : constant Long_Long_Integer := abs Value;
      Sign      : constant String := (if Value < 0 then "-" else "");
   begin
      if Magnitude > Long_Long_Integer (Natural'Last) then
         --  Beyond what the locale's digit table takes: the plain digits.
         declare
            Image : constant String := Long_Long_Integer'Image (Magnitude);
         begin
            return Sign & Image (Image'First + 1 .. Image'Last);
         end;
      end if;
      Gate.Seize;
      declare
         Result : constant String := Guikit.Display_Text.Digits_Text (Natural (Magnitude), Locale);
      begin
         Gate.Release;
         return Sign & Result;
      end;
   exception
      when others =>
         Gate.Release;
         raise;
   end Number;

   function Number (Value : Natural; Locale : String := "") return String is
     (Number (Long_Long_Integer (Value), Locale));

   function Counted
     (One_Key  : String;
      Many_Key : String;
      Count    : Natural;
      Locale   : String := "")
      return String
   is (Text ((if Count = 1 then One_Key else Many_Key), "count", Number (Count, Locale), Locale));

   --  English_Table for Tag: every message of the default catalogue without
   --  values, as Tag renders it, mapped to its English. Called holding Gate.
   procedure Make_English_Table (Tag : String) is
      Path : constant String := Share_Root & "/editor.catalog";
      File : Ada.Text_IO.File_Type;
      Lead : constant String := "en.";
   begin
      English_Table.Clear;
      English_Locale := Ada.Strings.Unbounded.To_Unbounded_String (Tag);
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line   : constant String := Ada.Text_IO.Get_Line (File);
            Equals : constant Natural := Ada.Strings.Fixed.Index (Line, " = ");
         begin
            if Equals > Line'First + Lead'Length
              and then Line (Line'First .. Line'First + Lead'Length - 1) = Lead
              and then Ada.Strings.Fixed.Index (Line (Equals .. Line'Last), "{") = 0
            then
               declare
                  Key     : constant String :=
                    Ada.Strings.Fixed.Trim (Line (Line'First + Lead'Length .. Equals - 1), Ada.Strings.Both);
                  English : constant String := Guikit.Localization.Text (Key, "en");
                  Shown   : constant String := Guikit.Localization.Text (Key, Tag);
               begin
                  --  The first message wins a rendering two messages share.
                  if not English_Table.Contains (Shown) then
                     English_Table.Insert (Shown, English);
                  end if;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
   exception
      when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error =>
         null;
   end Make_English_Table;

   function English_Of (Shown : String) return String is
      Tag : constant String := Effective ("");
   begin
      if Shown = "" or else Is_English (Tag) then
         return Shown;
      end if;
      Gate.Seize;
      if Ada.Strings.Unbounded.To_String (English_Locale) /= Tag then
         Make_English_Table (Tag);
      end if;
      declare
         Made  : constant String_Maps.Cursor := Produced.Find (Shown);
         Found : constant String_Maps.Cursor :=
           (if String_Maps.Has_Element (Made) then Made else English_Table.Find (Shown));
      begin
         if String_Maps.Has_Element (Found) then
            declare
               Result : constant String := String_Maps.Element (Found);
            begin
               Gate.Release;
               return Result;
            end;
         end if;
      end;
      Gate.Release;
      return Shown;
   exception
      when others =>
         Gate.Release;
         raise;
   end English_Of;

   function Has_Text (Key : String) return Boolean is
     (Text (Key, "en") /= Key);

   function Share_Root return String is
      Catalog : constant String := Hostkit.Resources.Beside_Executable ("share/editor.catalog");
   begin
      return
        (if Catalog /= "" then Ada.Directories.Containing_Directory (Catalog)
         else Hostkit.Fs.Join (Hostkit.Fs.Own_Executable_Directory, "share"));
   end Share_Root;

   procedure Locate_Locale_Data is
   begin
      Guikit.Locales.Locate_Locale_Data (Share_Root & "/i18n");
   end Locate_Locale_Data;

begin
   Guikit.Localization.Configure
     (Catalogue        => Share_Root & "/editor.catalog",
      Locale_Directory => Share_Root & "/locales",
      Prefix           => "editor",
      Names            => [Guikit.Localization.Argument_Of ("app", Application_Name)]);
end Editor.Localization;
