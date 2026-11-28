with Rose.Capabilities;

package Rose.Core.Sift_Client is

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Input  : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Standard_Error  : Rose.Capabilities.Capability;
      Least           : Natural := 0);

end Rose.Core.Sift_Client;
