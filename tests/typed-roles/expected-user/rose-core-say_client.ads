with Rose.Capabilities;

package Rose.Core.Say_Client is

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Count           : Natural := 1);

end Rose.Core.Say_Client;
