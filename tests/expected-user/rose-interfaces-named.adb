with Rose.Lists.Values;

package body Rose.Interfaces.Named is

   -----------
   -- Image --
   -----------

   function Image
     (Item : Badge_Colour)
      return String
   is (Rose.Lists.Values.Literal_Image
     (Badge_Colour'Pos (Item),
      "red green blue"));

   -----------
   -- Value --
   -----------

   function Value
     (Text : String)
      return Badge_Colour
   is (Badge_Colour'Val
     (Rose.Lists.Values.Literal_Position (Text, "red green blue")));

end Rose.Interfaces.Named;
