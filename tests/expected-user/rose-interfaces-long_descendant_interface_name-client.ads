with Rose.Capabilities;
with Rose.Words;

package Rose.Interfaces.Long_Descendant_Interface_Name.Client is

   type Long_Descendant_Interface_Name_Client is
     limited new Rose.Interfaces.Long_Descendant_Interface_Name
       .Long_Descendant_Interface_Name_Object
     with private;

   procedure Open_Cap_Set
     (Client : out Long_Descendant_Interface_Name_Client;
      Reset  : Rose.Capabilities.Capability;
      Value  : Rose.Capabilities.Capability);

   procedure Open
     (Client        : out Long_Descendant_Interface_Name_Client;
      Interface_Cap : Rose.Capabilities.Capability);

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Long_Descendant_Interface_Name_Client;

   procedure Close (Client : in out Long_Descendant_Interface_Name_Client);

   overriding procedure Reset
     (Item : in out Long_Descendant_Interface_Name_Client);

   overriding function Value
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Words.Word;

   overriding function Long_Descendant_Interface_Name_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability;

   overriding function Long_Ancestor_Interface_Name_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability;

   function Get_Interface_Cap
     (Item : Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability;

   function Get_Reset_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability;

   function Has_Reset_Operation
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Boolean;

   function Get_Value_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability;

   function Has_Value_Operation
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Boolean;

private

   type Long_Descendant_Interface_Name_Client is
     limited new Rose.Interfaces.Long_Descendant_Interface_Name
       .Long_Descendant_Interface_Name_Object
   with record
      Is_Open                                    : Boolean := False;
      Interface_Cap                              : Rose.Capabilities
        .Capability :=
        Rose.Capabilities.Null_Capability;
      Long_Ancestor_Interface_Name_Interface_Cap : Rose.Capabilities
        .Capability :=
        Rose.Capabilities.Null_Capability;
      Reset                                      : Rose.Capabilities
        .Capability :=
        Rose.Capabilities.Null_Capability;
      Value                                      : Rose.Capabilities
        .Capability :=
        Rose.Capabilities.Null_Capability;
   end record;

end Rose.Interfaces.Long_Descendant_Interface_Name.Client;
