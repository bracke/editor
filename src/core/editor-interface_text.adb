with Ada.Containers;
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Guikit.Display_Text;

with Editor.Localization;

package body Editor.Interface_Text is

   use Ada.Strings.Unbounded;
   use type Ada.Containers.Count_Type;

   package String_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => String,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   package String_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => String);

   --  A ui.* message with placeholders: Literals (1) {Names (1)} Literals (2)
   --  ... {Names (N)} Literals (N + 1).
   type Template is record
      Key      : Unbounded_String;
      Literals : String_Vectors.Vector;
      Names    : String_Vectors.Vector;
      Weight   : Natural := 0;
   end record;

   package Template_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Template);

   Max_Cached : constant := 4_096;

   --  A template needs this much literal text to be recognized: one that is
   --  mostly placeholders ("{a}/{b}") would claim a path or a name.
   Min_Template_Weight : constant := 3;

   Loaded    : Boolean := False;
   Exact     : String_Maps.Map;
   Templates : Template_Vectors.Vector;
   Cache     : String_Maps.Map;

   function Is_Continuation (Item : Character) return Boolean is
     (Character'Pos (Item) in 16#80# .. 16#BF#);

   function Columns (Text : String) return Natural is
      Count : Natural := 0;
   begin
      for Item of Text loop
         if not Is_Continuation (Item) then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Columns;

   function Head (Text : String; Max : Natural) return String is
      Count : Natural := 0;
   begin
      for Index in Text'Range loop
         if not Is_Continuation (Text (Index)) then
            if Count = Max then
               return Text (Text'First .. Index - 1);
            end if;
            Count := Count + 1;
         end if;
      end loop;
      return Text;
   end Head;

   --  A catalogue literal as it reads: '' is one apostrophe.
   function Unescaped (Text : String) return String is
      Result : Unbounded_String;
      Index  : Natural := Text'First;
   begin
      while Index <= Text'Last loop
         Append (Result, Text (Index));
         if Text (Index) = ''' and then Index < Text'Last and then Text (Index + 1) = ''' then
            Index := Index + 2;
         else
            Index := Index + 1;
         end if;
      end loop;
      return To_String (Result);
   end Unescaped;

   --  Value as a template; False when it is not one Shown can match (a plural
   --  or select argument, two placeholders with nothing between them).
   procedure Parse
     (Value  : String;
      Item   : in out Template;
      Usable : out Boolean)
   is
      Literal : Unbounded_String;
      Index   : Natural := Value'First;
   begin
      Usable := True;
      while Index <= Value'Last loop
         if Value (Index) = '{' then
            declare
               Close : constant Natural := Ada.Strings.Fixed.Index (Value (Index .. Value'Last), "}");
            begin
               if Close = 0 then
                  Usable := False;
                  return;
               end if;
               declare
                  Name : constant String := Value (Index + 1 .. Close - 1);
               begin
                  if Ada.Strings.Fixed.Index (Name, ",") > 0 then
                     Usable := False;
                     return;
                  elsif Name = "app" then
                     Append (Literal, Editor.Localization.Application_Name);
                  else
                     if Item.Names.Length > 0 and then Length (Literal) = 0 then
                        Usable := False;
                        return;
                     end if;
                     Item.Literals.Append (Unescaped (To_String (Literal)));
                     Item.Weight := Item.Weight + Length (Literal);
                     Item.Names.Append (Name);
                     Literal := Null_Unbounded_String;
                  end if;
               end;
               Index := Close + 1;
            end;
         else
            Append (Literal, Value (Index));
            Index := Index + 1;
         end if;
      end loop;
      Item.Literals.Append (Unescaped (To_String (Literal)));
      Item.Weight := Item.Weight + Length (Literal);
   end Parse;

   --  The ui.* messages of the default catalogue, read once.
   procedure Load is
      Path : constant String := Editor.Localization.Share_Root & "/editor.catalog";
      File : Ada.Text_IO.File_Type;
      Lead : constant String := "en.ui.";
   begin
      Loaded := True;
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line   : constant String := Ada.Text_IO.Get_Line (File);
            Equals : constant Natural := Ada.Strings.Fixed.Index (Line, " = ");
         begin
            if Equals > 0
              and then Line'Length > Lead'Length
              and then Line (Line'First .. Line'First + Lead'Length - 1) = Lead
            then
               declare
                  Key   : constant String :=
                    Ada.Strings.Fixed.Trim (Line (Line'First + 3 .. Equals - 1), Ada.Strings.Both);
                  Value : constant String :=
                    Ada.Strings.Fixed.Trim (Line (Equals + 3 .. Line'Last), Ada.Strings.Both);
                  Item   : Template;
                  Usable : Boolean;
               begin
                  Parse (Value, Item, Usable);
                  if Usable and then Item.Names.Length = 0 then
                     Exact.Include (Editor.Localization.Text (Key, "en"), Key);
                  elsif Usable and then Item.Weight >= Min_Template_Weight then
                     Item.Key := To_Unbounded_String (Key);
                     Templates.Append (Item);
                  end if;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
   exception
      when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error =>
         --  No catalogue: the interface stays in English.
         null;
   end Load;

   function All_Digits (Text : String) return Boolean is
     (Text'Length in 1 .. 9 and then (for all Item of Text => Item in '0' .. '9'));

   --  A captured value as Locale shows it.
   function Shown_Value (Raw : String; Locale : String) return String is
      --  Natural'Image's leading space is no part of the value.
      Value : constant String := Ada.Strings.Fixed.Trim (Raw, Ada.Strings.Both);
      Found : constant String_Maps.Cursor := Exact.Find (Value);
   begin
      if All_Digits (Value) then
         return Guikit.Display_Text.Digits_Text (Natural'Value (Value), Locale);
      elsif String_Maps.Has_Element (Found) then
         return Editor.Localization.Text (String_Maps.Element (Found), Locale);
      else
         return Value;
      end if;
   end Shown_Value;

   --  English matched against Item, its translation rendered; "" when it does
   --  not match.
   function Matched (Item : Template; English : String; Locale : String) return String is
      First_Literal : constant String := Item.Literals.First_Element;
      Last_Literal  : constant String := Item.Literals.Last_Element;
      Count         : constant Natural := Natural (Item.Names.Length);
      Arguments     : Editor.Localization.Argument_List (1 .. Count);
      Position      : Natural;
      Stop          : Natural;
   begin
      if English'Length < First_Literal'Length + Last_Literal'Length + Count
        or else English (English'First .. English'First + First_Literal'Length - 1) /= First_Literal
        or else English (English'Last - Last_Literal'Length + 1 .. English'Last) /= Last_Literal
      then
         return "";
      end if;
      Position := English'First + First_Literal'Length;
      Stop := English'Last - Last_Literal'Length;
      for Index in 1 .. Count loop
         declare
            Capture_End : Natural;
         begin
            if Index = Count then
               Capture_End := Stop;
            else
               declare
                  Next : constant String := Item.Literals (Index + 1);
                  Hit  : constant Natural :=
                    (if Position + 1 > Stop then 0
                     else Ada.Strings.Fixed.Index (English (Position + 1 .. Stop), Next));
               begin
                  if Hit = 0 then
                     return "";
                  end if;
                  Capture_End := Hit - 1;
               end;
            end if;
            if Capture_End < Position then
               return "";
            end if;
            Arguments (Index) :=
              Editor.Localization.Argument_Of
                (Item.Names (Index), Shown_Value (English (Position .. Capture_End), Locale));
            if Index < Count then
               declare
                  Next : constant String := Item.Literals (Index + 1);
               begin
                  Position := Capture_End + 1 + Next'Length;
               end;
            end if;
         end;
      end loop;
      declare
         Key      : constant String := To_String (Item.Key);
         Rendered : constant String := Editor.Localization.Text (Key, Arguments, Locale);
      begin
         return (if Rendered = Key then "" else Rendered);
      end;
   end Matched;

   function Translated (English : String; Locale : String) return String;

   --  English with a variant the catalogue holds once: a sentence with or
   --  without its final full stop, a label followed by the bracketed command
   --  names a surface offers (identifiers, never translated). "" when none.
   function Variant (English : String; Locale : String) return String is
      Open : constant Natural :=
        Ada.Strings.Fixed.Index (English, " [", Going => Ada.Strings.Backward);
   begin
      if English'Length > 1 and then English (English'Last) = '.' then
         declare
            Bare : constant String := English (English'First .. English'Last - 1);
         begin
            if Exact.Contains (Bare) then
               declare
                  Result : constant String := Translated (Bare, Locale);
               begin
                  return
                    (if Result /= "" and then Result (Result'Last) in '.' | '!' | '?' then Result
                     else Result & ".");
               end;
            end if;
         end;
      end if;
      if English'Length > 2 and then English (English'Last) = ']' and then Open > English'First then
         declare
            Head_Text : constant String := English (English'First .. Open - 1);
            Result    : constant String := Translated (Head_Text, Locale);
         begin
            if Result /= Head_Text then
               return Result & English (Open .. English'Last);
            end if;
         end;
      end if;
      return "";
   end Variant;

   function Translated (English : String; Locale : String) return String is
      Found : constant String_Maps.Cursor := Exact.Find (English);
      Best  : Unbounded_String;
      Score : Integer := -1;
   begin
      if String_Maps.Has_Element (Found) then
         declare
            Key      : constant String := String_Maps.Element (Found);
            Rendered : constant String := Editor.Localization.Text (Key, Locale);
         begin
            --  The English again is no translation: a template may still
            --  translate the parts of the text.
            if Rendered /= Key and then Rendered /= English then
               return Rendered;
            end if;
         end;
      end if;
      for Item of Templates loop
         if Item.Weight > Score then
            declare
               Result : constant String := Matched (Item, English, Locale);
            begin
               if Result /= "" then
                  Best := To_Unbounded_String (Result);
                  Score := Item.Weight;
               end if;
            end;
         end if;
      end loop;
      if Score >= 0 then
         return To_String (Best);
      end if;
      declare
         Other : constant String := Variant (English, Locale);
      begin
         return (if Other = "" then English else Other);
      end;
   end Translated;

   function Is_English (Tag : String) return Boolean is
     (Editor.Localization.Language_Of (Tag) = "en");

   function Effective (Locale : String) return String is
     (if Locale = "" then Editor.Localization.System_Locale else Editor.Localization.Normalize_Locale (Locale));

   function Keyed (Key : String; English : String; Locale : String := "") return String is
      Tag : constant String := Effective (Locale);
   begin
      if Is_English (Tag) then
         return English;
      end if;
      declare
         Rendered : constant String := Editor.Localization.Text (Key, Tag);
      begin
         return (if Rendered = Key then English else Rendered);
      end;
   end Keyed;

   function Shown (English : String; Locale : String := "") return String is
      Tag : constant String := Effective (Locale);
   begin
      if English = "" or else Is_English (Tag) then
         return English;
      end if;
      if not Loaded then
         Load;
      end if;
      declare
         Cache_Key : constant String := Tag & ASCII.NUL & English;
         Hit       : constant String_Maps.Cursor := Cache.Find (Cache_Key);
      begin
         if String_Maps.Has_Element (Hit) then
            return String_Maps.Element (Hit);
         end if;
         declare
            Result : constant String := Translated (English, Tag);
         begin
            if Natural (Cache.Length) >= Max_Cached then
               Cache.Clear;
            end if;
            Cache.Include (Cache_Key, Result);
            return Result;
         end;
      end;
   end Shown;

   function Shown_Parts (English : String; Separator : String := " | "; Locale : String := "") return String is
   begin
      if Is_English (Effective (Locale)) then
         return English;
      end if;
      declare
         Cut : constant Natural := Ada.Strings.Fixed.Index (English, Separator);
      begin
         if Cut = 0 then
            return Shown (English, Locale);
         end if;
         return Shown (English (English'First .. Cut - 1), Locale) & Separator
           & Shown_Parts (English (Cut + Separator'Length .. English'Last), Separator, Locale);
      end;
   end Shown_Parts;

end Editor.Interface_Text;
