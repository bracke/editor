with Ada.Strings.Unbounded;

package body Editor.Screen_Reader is

   use Ada.Strings.Unbounded;
   use type Guikit.Draw.Accessibility_Role;

   Gathering : Boolean := False;
   Gathered  : Node_Vector;
   Last      : Node_Vector;

   procedure Begin_Frame is
   begin
      Gathered.Clear;
      Gathering := True;
   end Begin_Frame;

   procedure End_Frame is
   begin
      if Gathering then
         Last := Gathered;
         Gathered.Clear;
         Gathering := False;
      end if;
   end End_Frame;

   procedure Add (Nodes : Node_Vector) is
   begin
      if Gathering then
         Gathered.Append (Nodes);
      end if;
   end Add;

   procedure Add (Node : Guikit.Draw.Accessibility_Node) is
   begin
      if Gathering then
         Gathered.Append (Node);
      end if;
   end Add;

   function Frame_Nodes return Node_Vector is (Last);

   function Node
     (Role        : Guikit.Draw.Accessibility_Role;
      X, Y        : Integer;
      Width       : Natural;
      Height      : Natural;
      Name        : String;
      Description : String := "";
      Selected    : Boolean := False;
      Focused     : Boolean := False;
      Enabled     : Boolean := True) return Guikit.Draw.Accessibility_Node is
     ((Role        => Role,
       X           => Natural (Integer'Max (X, 0)),
       Y           => Natural (Integer'Max (Y, 0)),
       Width       => Width,
       Height      => Height,
       Name        => To_Unbounded_String (Name),
       Description => To_Unbounded_String (Description),
       Enabled     => Enabled,
       Selected    => Selected,
       Focused     => Focused));

   procedure Name_Unnamed (Nodes : in out Node_Vector; Role : Guikit.Draw.Accessibility_Role; Name : String) is
   begin
      for Item of Nodes loop
         if Item.Role = Role and then Length (Item.Name) = 0 then
            Item.Name := To_Unbounded_String (Name);
         end if;
      end loop;
   end Name_Unnamed;

   procedure Name_Unnamed_Lists (Nodes : in out Node_Vector; Name : String) is
   begin
      Name_Unnamed (Nodes, Guikit.Draw.Role_List, Name);
   end Name_Unnamed_Lists;

   procedure Name_Unnamed_Dialogs (Nodes : in out Node_Vector; Name : String) is
   begin
      Name_Unnamed (Nodes, Guikit.Draw.Role_Dialog, Name);
   end Name_Unnamed_Dialogs;

   procedure Focus_Selected_Item (Nodes : in out Node_Vector) is
      List : Natural := 0;
   begin
      for Index in Nodes.First_Index .. Nodes.Last_Index loop
         if Nodes (Index).Role = Guikit.Draw.Role_List then
            List := Index;
            exit;
         end if;
      end loop;
      if List = 0 then
         return;
      end if;
      for Index in List + 1 .. Nodes.Last_Index loop
         if Nodes (Index).Role = Guikit.Draw.Role_List_Item and then Nodes (Index).Selected then
            Nodes (Index).Focused := True;
            return;
         end if;
      end loop;
      Nodes (List).Focused := True;
   end Focus_Selected_Item;

   function Encloses (Outer, Inner : Guikit.Draw.Accessibility_Node) return Boolean is
     (Inner.X >= Outer.X
      and then Inner.Y >= Outer.Y
      and then Inner.X + Inner.Width <= Outer.X + Outer.Width
      and then Inner.Y + Inner.Height <= Outer.Y + Outer.Height);

   function Centre (Item : Guikit.Draw.Accessibility_Node; Then_Enter : Boolean := False) return Action is
     ((Kind       => Click,
       X          => Item.X + Item.Width / 2,
       Y          => Item.Y + Item.Height / 2,
       Steps      => 0,
       Then_Enter => Then_Enter));

   --  The list a list item belongs to: the nearest list drawn before it that
   --  encloses it.
   function List_Of (Nodes : Node_Vector; Item : Positive) return Natural is
   begin
      for Index in reverse Nodes.First_Index .. Item - 1 loop
         if Nodes (Index).Role = Guikit.Draw.Role_List and then Encloses (Nodes (Index), Nodes (Item)) then
            return Index;
         end if;
      end loop;
      return 0;
   end List_Of;

   function In_Dialog (Nodes : Node_Vector; Item : Positive) return Boolean is
     (for some Index in Nodes.First_Index .. Item - 1 =>
        Nodes (Index).Role = Guikit.Draw.Role_Dialog and then Encloses (Nodes (Index), Nodes (Item)));

   --  The list item's row among its list's items, and the selected one's;
   --  0 for none.
   procedure Rows_Of
     (Nodes    : Node_Vector;
      List     : Positive;
      Item     : Positive;
      Target   : out Natural;
      Selected : out Natural)
   is
      Row : Natural := 0;
   begin
      Target := 0;
      Selected := 0;
      for Index in List + 1 .. Nodes.Last_Index loop
         if Nodes (Index).Role = Guikit.Draw.Role_List_Item
           and then List_Of (Nodes, Index) = List
         then
            Row := Row + 1;
            if Index = Item then
               Target := Row;
            end if;
            if Nodes (Index).Selected and then Selected = 0 then
               Selected := Row;
            end if;
         end if;
      end loop;
   end Rows_Of;

   function Action_For (Nodes : Node_Vector; Node : Natural; Kind : Request_Kind) return Action is
   begin
      if Node = 0 or else Node > Nodes.Last_Index then
         return (others => <>);
      end if;
      declare
         Item : constant Guikit.Draw.Accessibility_Node := Nodes (Node);
      begin
         case Item.Role is
            when Guikit.Draw.Role_Tab =>
               return Centre (Item);
            when Guikit.Draw.Role_Button | Guikit.Draw.Role_Check_Box | Guikit.Draw.Role_Menu_Item =>
               return (if Kind = Activate_Request and then Item.Enabled then Centre (Item) else (others => <>));
            when Guikit.Draw.Role_List_Item =>
               declare
                  List : constant Natural := List_Of (Nodes, Node);
               begin
                  if List = 0 or else not In_Dialog (Nodes, List) then
                     return Centre (Item);
                  end if;
                  declare
                     Target   : Natural;
                     Selected : Natural;
                  begin
                     Rows_Of (Nodes, List, Node, Target, Selected);
                     if Target = 0 or else Selected = 0
                       or else (Target = Selected and then Kind /= Activate_Request)
                     then
                        return (others => <>);
                     end if;
                     return
                       (Kind       => Move_Selection,
                        X          => 0,
                        Y          => 0,
                        Steps      => Target - Selected,
                        Then_Enter => Kind = Activate_Request);
                  end;
               end;
            when others =>
               return (others => <>);
         end case;
      end;
   end Action_For;

end Editor.Screen_Reader;
