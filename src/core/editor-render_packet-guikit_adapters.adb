with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Editor.Fonts;
with Editor.Layout;
with Editor.Theme;
with Editor.Unicode;
with Editor.UTF8;
with Editor.View;
with Guikit.Bidi;
with Guikit.Draw;
with Guikit.Item_Grid;

package body Editor.Render_Packet.Guikit_Adapters is

   use type Editor.Render_Packet.C_Int;

   function Current_Guikit_Theme return Guikit.Draw.Theme_Kind is
   begin
      if Editor.Theme.Active_Theme_Id = "light" then
         return Guikit.Draw.Theme_Light;
      else
         return Guikit.Draw.Theme_Dark;
      end if;
   end Current_Guikit_Theme;

   function To_Guikit_Color
     (Color : Guikit.Draw.Render_Color) return Editor.Theme.Color_RGB
   is
      Palette : constant Guikit.Draw.Palette_Color :=
        Guikit.Draw.Color_For (Color, Current_Guikit_Theme);
   begin
      return Editor.Theme.RGB (Palette.R, Palette.G, Palette.B);
   end To_Guikit_Color;

   procedure Push_Guikit_Rectangle
     (Packet : in out Editor.Render_Packet.Render_Packet;
      Layer  : Editor.Render_Layers.Render_Layer;
      Rect   : Guikit.Draw.Rectangle_Command)
   is
      Color : constant Editor.Theme.Color_RGB := To_Guikit_Color (Rect.Color);
   begin
      if Packet.Rect_Count < Editor.Render_Packet.C_Int (Editor.Render_Packet.Max_Rectangles) then
         Packet.Rects (Integer (Packet.Rect_Count)).Layer := Editor.Render_Layers.To_C (Layer);
         Packet.Rects (Integer (Packet.Rect_Count)).X := Editor.Render_Packet.C_Float (Rect.X);
         Packet.Rects (Integer (Packet.Rect_Count)).Y := Editor.Render_Packet.C_Float (Rect.Y);
         Packet.Rects (Integer (Packet.Rect_Count)).W := Editor.Render_Packet.C_Float (Rect.Width);
         Packet.Rects (Integer (Packet.Rect_Count)).H := Editor.Render_Packet.C_Float (Rect.Height);
         Packet.Rects (Integer (Packet.Rect_Count)).R := Editor.Render_Packet.C_Float (Color.R);
         Packet.Rects (Integer (Packet.Rect_Count)).G := Editor.Render_Packet.C_Float (Color.G);
         Packet.Rects (Integer (Packet.Rect_Count)).B := Editor.Render_Packet.C_Float (Color.B);
         Packet.Rect_Count := Packet.Rect_Count + 1;
      end if;
   end Push_Guikit_Rectangle;

   procedure Push_Guikit_Text
     (Packet : in out Editor.Render_Packet.Render_Packet;
      Layer  : Editor.Render_Layers.Render_Layer;
      Cmd    : Guikit.Draw.Text_Command)
   is
      Cursor_X : Float := Float (Cmd.X);
      Text     : constant String := To_String (Cmd.Text);
      Color    : constant Editor.Theme.Color_RGB := To_Guikit_Color (Cmd.Color);
      Cell_W   : constant Natural := Editor.Layout.Cell_W;
      Cell_H   : constant Positive := Editor.Layout.Cell_H;

      --  One cell per character, not per byte: the chrome's text is UTF-8 (a
      --  translated label, a file name with an accent), and drawing it a byte
      --  at a time drew each byte of a letter as a Latin-1 glyph of its own.
      procedure Push_Code (Code : Editor.Unicode.Code_Point) is
         M : Editor.Fonts.Glyph_Metric;
      begin
         if Wide_Wide_Character'Pos (Code) not in
              Character'Pos (ASCII.NUL) | Character'Pos (ASCII.CR) | Character'Pos (ASCII.LF)
           and then Editor.Fonts.Get_Glyph (Code, M)
         then
            Editor.Fonts.Check_Glyph_Fits_Cell (M, Cell_W, Cell_H);
            if M.W > 0.0 and then M.H > 0.0 then
               if Packet.Glyph_Count < Editor.Render_Packet.C_Int (Editor.Render_Packet.Max_Glyphs) then
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).Layer := Editor.Render_Layers.To_C (Layer);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).X :=
                    Editor.Render_Packet.C_Float
                      (Float'Floor (Cursor_X + M.Bearing_X + 0.5));
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).Y :=
                    Editor.Render_Packet.C_Float
                      (Float'Floor
                         (Float (Cmd.Y)
                          + Float'Max
                              (0.0,
                               (Float (Cell_H)
                                - (Editor.Fonts.Ascent - Editor.Fonts.Descent))
                               / 2.0)
                          + Editor.Fonts.Ascent
                          - M.Bearing_Y
                          + 0.5));
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).W := Editor.Render_Packet.C_Float (M.W);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).H := Editor.Render_Packet.C_Float (M.H);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).U0 := Editor.Render_Packet.C_Float (M.U0);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).V0 := Editor.Render_Packet.C_Float (M.V0);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).U1 := Editor.Render_Packet.C_Float (M.U1);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).V1 := Editor.Render_Packet.C_Float (M.V1);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).R  := Editor.Render_Packet.C_Float (Color.R);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).G  := Editor.Render_Packet.C_Float (Color.G);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).B  := Editor.Render_Packet.C_Float (Color.B);
                  Packet.Glyphs (Integer (Packet.Glyph_Count)).Colour :=
                    (if M.Colour then 1 else 0);
                  Packet.Glyph_Count := Packet.Glyph_Count + 1;
               end if;
            end if;
         end if;
         Cursor_X := Cursor_X + Float (Cell_W);
      end Push_Code;
      --  Text without a character cut short at its end: the chrome truncates
      --  to a cell count by bytes in places, and a translated label can lose
      --  the tail of its last letter there.
      function Complete_Last return Natural is
         Lead : Natural := Text'Last;
      begin
         while Lead >= Text'First
           and then Lead > Text'Last - 3
           and then Character'Pos (Text (Lead)) in 16#80# .. 16#BF#
         loop
            Lead := Lead - 1;
         end loop;
         if Lead < Text'First then
            return Text'Last;
         end if;
         declare
            Byte   : constant Natural := Character'Pos (Text (Lead));
            Needed : constant Natural :=
              (if Byte >= 16#F0# then 4 elsif Byte >= 16#E0# then 3 elsif Byte >= 16#C0# then 2 else 1);
         begin
            return (if Text'Last - Lead + 1 < Needed then Lead - 1 else Text'Last);
         end;
      end Complete_Last;
      function Has_Glyph (Codepoint : Natural) return Boolean is
         M : Editor.Fonts.Glyph_Metric;
      begin
         return Codepoint <= 16#10FFFF#
           and then Editor.Fonts.Get_Glyph (Wide_Wide_Character'Val (Codepoint), M);
      end Has_Glyph;

      Shown : constant String := Text (Text'First .. Complete_Last);
   begin
      if not Guikit.Bidi.Needs_Layout (Shown) then
         Editor.UTF8.Decode_UTF8 (Shown, Push_Code'Access);
         return;
      end if;
      --  Hebrew, Arabic and the like in the interface's own words (a
      --  translated label): drawn in display order, Arabic letters joined, as
      --  guikit draws them. The line still starts where it would have.
      declare
         Laid  : constant Guikit.Bidi.Line := Guikit.Bidi.Lay_Out (Shown, Has_Glyph'Access);
         Start : constant Float := Cursor_X;
         Cells : Natural := 0;
      begin
         for Item of Laid.Clusters loop
            Cursor_X := Start + Float (Cells * Cell_W);
            for Index in Item.Glyph_First .. Item.Glyph_First + Item.Glyph_Count - 1 loop
               declare
                  Before : constant Float := Cursor_X;
               begin
                  Push_Code (Wide_Wide_Character'Val (Laid.Glyphs (Index)));
                  --  Marks share their base letter's cell.
                  Cursor_X := Before;
               end;
            end loop;
            Cells := Cells + Item.Units;
         end loop;
      end;
   end Push_Guikit_Text;

   procedure Push_Item_Grid_Background
     (Packet : in out Editor.Render_Packet.Render_Packet;
      Layer  : Editor.Render_Layers.Render_Layer;
      Clip_Width  : Natural;
      Clip_Height : Natural;
      X, Y, W, H  : Float;
      Kind        : Guikit.Item_Grid.Background_Kind)
   is
      Rects : Guikit.Draw.Rectangle_Command_Vectors.Vector;
      Cell  : constant Guikit.Item_Grid.Item_Layout :=
        (X => Natural (Float'Floor (X)),
         Y => Natural (Float'Floor (Y)),
         Width => Natural (Float'Floor (W)),
         Height => Natural (Float'Floor (H)),
         others => <>);
   begin
      Guikit.Item_Grid.Draw_Item_Background
        (Rectangles      => Rects,
         Clip_Width      => Clip_Width,
         Clip_Height     => Clip_Height,
         Cell            => Cell,
         Kind            => Kind,
         Selection_Color => Guikit.Draw.Selection_Color,
         Hover_Color     => Guikit.Draw.Hover_Color,
         Border_Color    => Guikit.Draw.Border_Color,
         Alternate_Color => Guikit.Draw.Alternate_Row_Color);

      for R of Rects loop
         Push_Guikit_Rectangle (Packet, Layer, R);
      end loop;
   end Push_Item_Grid_Background;

end Editor.Render_Packet.Guikit_Adapters;
