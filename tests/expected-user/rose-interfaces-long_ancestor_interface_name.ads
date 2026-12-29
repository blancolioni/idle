with Rose.Capabilities;
with Rose.Objects;

package Rose.Interfaces.Long_Ancestor_Interface_Name is

   Long_Ancestor_Interface_Name_Interface : constant Rose.Objects
     .Endpoint_Id :=
     16#4AEB_F290_1D94_4002#;

   Reset_Endpoint                         : constant Rose.Objects
     .Endpoint_Id :=
     16#21D2_0F70_6253_E9F1#;

   Reset_Index                            : constant := 0;

   Subprogram_Count                       : constant := 1;

   type Long_Ancestor_Interface_Name_Object is limited interface;

   function Long_Ancestor_Interface_Name_Cap
     (Item : in out Long_Ancestor_Interface_Name_Object)
      return Rose.Capabilities.Capability is abstract;

   procedure Reset
     (Item : in out Long_Ancestor_Interface_Name_Object) is abstract;

end Rose.Interfaces.Long_Ancestor_Interface_Name;
