public with sharing class AgentforceObjectDeploy {
    
    @InvocableMethod(label='Deploy Object' description='Deploys object from preview JSON')
    public static List<DeployResponse> deployObject(List<DeployRequest> requests) {
        List<DeployResponse> responses = new List<DeployResponse>();
        
        for (DeployRequest request : requests) {
            DeployResponse response = new DeployResponse();
            
            String deployPrompt = 'DEPLOY:' + request.previewJson;
            String result = AgentforceExtension.createObjectFromPrompt(deployPrompt);
            
            response.deployResult = result;
            response.success = result.contains('SUCCESS:');
            
            responses.add(response);
        }
        
        return responses;
    }
    
    public class DeployRequest {
        @InvocableVariable(label='Preview JSON' required=true)
        public String previewJson;
    }
    
    public class DeployResponse {
        @InvocableVariable(label='Deploy Result')
        public String deployResult;
        @InvocableVariable(label='Success')
        public Boolean success;
    }
}