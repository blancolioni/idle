with Rose.Capabilities;

package Rose.Core.Touch_Client is

   procedure Call
     (Endpoint  : Rose.Capabilities.Capability;
      Name      : String;
      Directory : Rose.Capabilities.Capability;
      Template  : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability);

end Rose.Core.Touch_Client;
