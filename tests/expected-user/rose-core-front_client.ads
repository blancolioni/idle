with Rose.Capabilities;

package Rose.Core.Front_Client is

   procedure Call
     (Endpoint         : Rose.Capabilities.Capability;
      Target           : Rose.Capabilities.Capability;
      Target_Interrupt : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Home             : Rose.Capabilities.Capability);

end Rose.Core.Front_Client;
