with Ada.Strings.Unbounded;
with Textrender; use Textrender;
with Editor.Font_Config;

package body Editor.Fonts.Init is

   Initialized : Boolean := False;
   --  The font file loaded.
   Loaded      : Ada.Strings.Unbounded.Unbounded_String;

   procedure Load;

   procedure Initialize is
   begin
      if Initialized then
         return;
      end if;
      Load;
      Initialized := True;
   end Initialize;

   procedure Use_Font (Path : String) is
      use type Ada.Strings.Unbounded.Unbounded_String;
   begin
      Editor.Font_Config.Set_Chosen (Path);
      if Initialized and then Loaded /= Ada.Strings.Unbounded.To_Unbounded_String (Editor.Font_Config.Font_Path)
      then
         Load;
      end if;
   end Use_Font;

   procedure Load is
      Status : Textrender.Status_Code;
      Path   : constant String := Editor.Font_Config.Font_Path;
   begin
      Loaded := Ada.Strings.Unbounded.To_Unbounded_String (Path);
      Status :=
        Textrender.Load_Font
          (R            => Editor.Fonts.Backend.all,
           Path         => Path,
           Pixel_Size   => Editor.Font_Config.Font_Size_Px,
           Cell_Width   => Editor.Font_Config.Cell_W,
           Cell_Height  => Editor.Font_Config.Cell_H,
           Atlas_Width  => Editor.Font_Config.Atlas_Width,
           Atlas_Height => Editor.Font_Config.Atlas_Height);

      pragma Assert
        (Status = Textrender.Success,
         "Failed to load editor font");

      --  Emoji last, and only if the host has one: the chain is resolved by
      --  asking each font whether it maps a codepoint and taking the first that
      --  says yes, and an emoji font maps far more than emoji.
      if Editor.Font_Config.Emoji_Font_Path /= "" then
         declare
            Fallback : constant Textrender.Status_Code :=
              Textrender.Add_Fallback_Font
                (Editor.Fonts.Backend.all, Editor.Font_Config.Emoji_Font_Path);
         begin
            --  A font that will not load is not worth failing to start over.
            pragma Unreferenced (Fallback);
         end;
      end if;
   end Load;

   function Is_Initialized return Boolean is
   begin
      return Initialized;
   end Is_Initialized;

end Editor.Fonts.Init;