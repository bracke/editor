with Editor.Localization;

package body Editor.Interface_Text is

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

   function Tail (Text : String; Max : Natural) return String is
      Count : constant Natural := Columns (Text);
   begin
      if Count <= Max then
         return Text;
      end if;
      declare
         Skip  : constant Natural := Count - Max;
         Seen  : Natural := 0;
      begin
         for Index in Text'Range loop
            if not Is_Continuation (Text (Index)) then
               if Seen = Skip then
                  return Text (Index .. Text'Last);
               end if;
               Seen := Seen + 1;
            end if;
         end loop;
         return "";
      end;
   end Tail;

   function Effective (Locale : String) return String is
     (if Locale = "" then Editor.Localization.System_Locale else Editor.Localization.Normalize_Locale (Locale));

   function Keyed (Key : String; English : String; Locale : String := "") return String is
      Tag : constant String := Effective (Locale);
   begin
      if Editor.Localization.Language_Of (Tag) = "en" then
         return English;
      end if;
      declare
         Rendered : constant String := Editor.Localization.Text (Key, Tag);
      begin
         return (if Rendered = Key then English else Rendered);
      end;
   end Keyed;

end Editor.Interface_Text;
