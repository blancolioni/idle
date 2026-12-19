with Rose.Capabilities;

package Rose.Core.Upper_Client is

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Input  : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Standard_Error  : Rose.Capabilities.Capability);

end Rose.Core.Upper_Client;
