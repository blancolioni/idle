with Rose.Capabilities;
with Rose.Invocation;

package Rose.Interfaces.Files.Directory.Client is

   type Directory_Client is private;

   procedure Open_Cap_Set
     (Client      : out Directory_Client;
      Entry_Count : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Directory_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   procedure Close (Client : in out Directory_Client);

   function Entry_Count (Item : Directory_Client) return Natural;

   function Get_Interface_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability;

   function Get_Entry_Count_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability;

   function Has_Entry_Count_Operation (Item : Directory_Client) return Boolean;

   function Has_Error return Boolean;

   function Get_Last_Error return Rose.Invocation.Invocation_Error;

private

   type Directory_Client is record
      Is_Open       : Boolean := False;
      Interface_Cap : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Entry_Count   : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Files.Directory.Client;
