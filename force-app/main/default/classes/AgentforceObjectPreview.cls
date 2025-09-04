public with sharing class AgentforceObjectPreview {
    
    @InvocableMethod(label='Create Object Preview' description='Creates Salesforce object preview for Agentforce')
    public static List<ObjectPreviewResponse> createObjectPreview(List<ObjectPreviewRequest> requests) {
        List<ObjectPreviewResponse> responses = new List<ObjectPreviewResponse>();
        
        for (ObjectPreviewRequest request : requests) {
            ObjectPreviewResponse response = new ObjectPreviewResponse();
            
            String sessionId = String.isNotBlank(request.sessionId) ? request.sessionId : 
                              'agent_' + DateTime.now().getTime() + '_' + Math.random().toString().substring(2, 8);
            
            // Check if this is a deploy request
            if (request.userMessage != null && request.userMessage.toLowerCase().contains('deploy')) {
                
                // Handle deployment requests
                if (String.isNotBlank(request.previewJson) && !request.previewJson.equals('DEPLOYED')) {
                    // Deploy from existing preview JSON
                    String result = deployFromPreview(request.previewJson);
                    response.previewJson = 'DEPLOYED';
                    response.sessionId = sessionId;
                    response.success = result.contains('SUCCESS:');
                    response.responseMessage = result;
                } else if (request.previewJson != null && request.previewJson.equals('DEPLOYED')) {
                    // Already deployed - reject further deployment attempts
                    response.previewJson = 'DEPLOYED';
                    response.sessionId = sessionId;
                    response.success = false;
                    response.responseMessage = 'ERROR: Object already deployed. Create a new object to deploy again.';
                } else {
                    // No preview data to deploy
                    response.previewJson = 'ERROR';
                    response.sessionId = sessionId;
                    response.success = false;
                    response.responseMessage = 'ERROR: No object preview available to deploy. Please create an object first.';
                }
            } else {
                // Regular preview generation with session continuity
                String enhancedPrompt = request.userMessage;
                
                // If previewJson exists, this is a modification request
                if (String.isNotBlank(request.previewJson) && !request.previewJson.equals('DEPLOYED')) {
                    try {
                        Map<String, Object> existingObject = (Map<String, Object>) JSON.deserializeUntyped(request.previewJson);
                        String objectName = (String) existingObject.get('objectName');
                        enhancedPrompt = 'Current object structure: ' + request.previewJson + '. ' +
                                       'User modification request: "' + request.userMessage + '". ' +
                                       'Apply the requested changes to the existing ' + objectName + ' object and return the updated structure.';
                    } catch (Exception e) {
                        System.debug('Failed to parse previewJson for modification: ' + e.getMessage());
                    }
                }
                
                String result = AgentforceExtension.createObjectWithSession(enhancedPrompt, sessionId, request.conversationHistory);
                response.previewJson = result;
                response.sessionId = sessionId;
                response.success = !result.startsWith('ERROR:');
                response.responseMessage = response.success ? 'Object preview generated successfully!' : result;
            }
            
            responses.add(response);
        }
        
        return responses;
    }
    
    private static String deployFromPreview(String previewJson) {
        if (String.isBlank(previewJson)) {
            return 'ERROR: No preview data to deploy';
        }
        
        try {
            // Parse preview JSON to extract object structure
            Map<String, Object> previewData = (Map<String, Object>) JSON.deserializeUntyped(previewJson);
            
            // Create deployment JSON without preview metadata
            Map<String, Object> deployData = new Map<String, Object>{
                'objectName' => previewData.get('objectName'),
                'description' => previewData.get('description'),
                'fields' => previewData.get('fields')
            };
            
            String deployPrompt = 'DEPLOY:' + JSON.serialize(deployData);
            return AgentforceExtension.createObjectFromPrompt(deployPrompt);
            
        } catch (Exception e) {
            return 'ERROR: Failed to deploy from preview: ' + e.getMessage();
        }
    }
    
    public class ObjectPreviewRequest {
        @InvocableVariable(label='User Message' required=true)
        public String userMessage;
        @InvocableVariable(label='Session ID')
        public String sessionId;
        @InvocableVariable(label='Conversation History')
        public String conversationHistory;
        @InvocableVariable(label='Preview JSON')
        public String previewJson;
    }
    
    public class ObjectPreviewResponse {
        @InvocableVariable(label='Preview JSON')
        public String previewJson;
        @InvocableVariable(label='Session ID')
        public String sessionId;
        @InvocableVariable(label='Success')
        public Boolean success;
        @InvocableVariable(label='Response Message')
        public String responseMessage;
    }
    

}