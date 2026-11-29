with Ada.Strings.Unbounded;

with Idle.Syntax;

package Idle.Units is

   --  The aspects that give an integer type a unit (idle#118, Rose ADR
   --  0049, section 5):
   --
   --    type Bytes    is new Word_64    with Unit => "B", Prefixes => Binary;
   --    type Duration is new Integer_64 with Unit => "ns";
   --    type Time     is new Word_64
   --      with Unit => "ns", Epoch => "1970-01-01T00:00:00Z";
   --
   --  Unit names the unit a value is stored in. Prefixes is Decimal, the
   --  default, or Binary, and says how the display form scales it. Epoch
   --  marks a moment: the value counts its unit since then. A field table
   --  carries all three, and the canonical text form ignores them.

   use Ada.Strings.Unbounded;

   type Prefix_Kind is (No_Prefixes, Decimal, Binary);
   --  How a unit is scaled for display. No_Prefixes is for a type that
   --  has no unit. The field table writes Prefix_Kind'Pos.

   type Unit_Info is record
      Symbol   : Unbounded_String;
      --  The unit's symbol, or "" for a type with no unit.
      Prefixes : Prefix_Kind := No_Prefixes;
      Epoch    : Unbounded_String;
      --  The epoch, as written, or "" for a type that isn't a moment.
   end record;

   No_Unit : constant Unit_Info := (others => <>);

   procedure Check
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration;
      OK    : in out Boolean);
   --  Report the aspects of Item, a type declared by Owner, that are
   --  wrong: an aspect that isn't Unit, Prefixes or Epoch, one given
   --  twice, a value of the wrong kind, Prefixes or Epoch without Unit,
   --  and any of them on a type that isn't an integer type. Set OK to
   --  False if there is one.

   function Unit_Of
     (Owner     : Idle.Syntax.Interface_Declaration;
      Reference : Idle.Syntax.Type_Reference)
      return Unit_Info;
   --  The unit of the type named by Reference in a declaration of Owner.
   --  A derived type that gives none of the aspects has its parent's. A
   --  type with Unit and no Prefixes is Decimal. No_Unit for a type with
   --  no unit, including a predefined type.

end Idle.Units;
