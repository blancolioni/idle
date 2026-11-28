with Rose.Capabilities;

package Rose.Core.Index_Client is

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Count           : Natural := 3);

end Rose.Core.Index_Client;
