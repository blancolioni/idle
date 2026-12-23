with Idle.Hierarchy;

package Idle.Member_Table is

   --  The table of every interface's members (Rose ADR 0075, section 2),
   --  which Rose's restore reads to declare members for a server built
   --  before members were declared (rose#2023). It is an Ada package,
   --  Rose.Interfaces.Member_Table, in the file
   --  rose-interfaces-member_table.ads:
   --
   --    Members    : the endpoint ids of members, interface by interface;
   --    Interfaces : for each interface, in increasing order of its
   --                 endpoint id, the id and the slice of Members that
   --                 holds its members.
   --
   --  An interface's members are its subprograms with the ids that its
   --  own package gives them, inherited ones included, which are the ids
   --  that its generated server declares and its clients bind. An
   --  interface with no subprograms has no server, and isn't in the
   --  table.

   procedure Write
     (Items            : Idle.Hierarchy.Interface_Vectors.Vector;
      Output_Directory : String);
   --  Write the table of the interfaces among Items to Output_Directory.
   --  Items that aren't interfaces are left out, and so is a second
   --  interface with the same id.

end Idle.Member_Table;
