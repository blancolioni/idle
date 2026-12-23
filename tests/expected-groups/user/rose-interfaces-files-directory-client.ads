with Rose.Capabilities;

package Rose.Interfaces.Files.Directory.Client is

   type Directory_Client is
     limited new Rose.Interfaces.Files.Directory.Directory_Object
     with private;

   procedure Open_Cap_Set
     (Client      : out Directory_Client;
      Entry_Count : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Directory_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Directory_Client;

   procedure Close (Client : in out Directory_Client);

   overriding function Entry_Count
     (Item : in out Directory_Client)
      return Natural;

   overriding function Directory_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability;

   function Get_Interface_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability;

   function Get_Entry_Count_Cap
     (Item : in out Directory_Client)
      return Rose.Capabilities.Capability;

   function Has_Entry_Count_Operation
     (Item : in out Directory_Client)
      return Boolean;

private

   type Directory_Client is
     limited new Rose.Interfaces.Files.Directory.Directory_Object
   with record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Entry_Count   : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Files.Directory.Client;
