with Rose.Capabilities;

package Rose.Core.Quiet_Client is

   procedure Call
     (Endpoint      : Rose.Capabilities.Capability;
      Handle_Signal : Rose.Capabilities.Capability;
      Name          : String);

end Rose.Core.Quiet_Client;
