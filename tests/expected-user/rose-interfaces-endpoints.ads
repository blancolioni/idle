with Rose.Capabilities;
with Rose.Objects;

package Rose.Interfaces.Endpoints is

   Endpoints_Interface : constant Rose.Objects.Endpoint_Id :=
     16#35B7_6EA5_5E64_6377#;

   Find_Endpoint       : constant Rose.Objects.Endpoint_Id :=
     16#DCA5_BF42_043E_1ADC#;

   Forget_Endpoint     : constant Rose.Objects.Endpoint_Id :=
     16#A032_2142_3300_7BBB#;

   Find_Index          : constant := 0;

   Forget_Index        : constant := 1;

   Subprogram_Count    : constant := 2;

   type Endpoints_Object is limited interface;

   function Endpoints_Cap
     (Item : in out Endpoints_Object)
      return Rose.Capabilities.Capability is abstract;

   function Find
     (Item : in out Endpoints_Object;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural is abstract;

   procedure Forget
     (Item : in out Endpoints_Object;
      Kind : Rose.Objects.Endpoint_Id) is abstract;

end Rose.Interfaces.Endpoints;
