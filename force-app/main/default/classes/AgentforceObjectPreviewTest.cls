@IsTest
public class AgentforceObjectPreviewTest {
    
    @IsTest
    static void testCreateObjectPreview() {
        AgentforceObjectPreview.ObjectPreviewRequest request = new AgentforceObjectPreview.ObjectPreviewRequest();
        request.userMessage = 'Create a Product object with name and price fields';
        
        Test.startTest();
        List<AgentforceObjectPreview.ObjectPreviewResponse> responses = 
            AgentforceObjectPreview.createObjectPreview(new List<AgentforceObjectPreview.ObjectPreviewRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].sessionId);
        System.assertNotEquals(null, responses[0].previewJson);
    }
    
    @IsTest
    static void testDeployRequest() {
        AgentforceObjectPreview.ObjectPreviewRequest request = new AgentforceObjectPreview.ObjectPreviewRequest();
        request.userMessage = 'deploy this object';
        request.previewJson = '{"objectName":"Test","description":"Test object","fields":[]}';
        
        Test.startTest();
        List<AgentforceObjectPreview.ObjectPreviewResponse> responses = 
            AgentforceObjectPreview.createObjectPreview(new List<AgentforceObjectPreview.ObjectPreviewRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals('DEPLOYED', responses[0].previewJson);
    }
    
    @IsTest
    static void testAlreadyDeployed() {
        AgentforceObjectPreview.ObjectPreviewRequest request = new AgentforceObjectPreview.ObjectPreviewRequest();
        request.userMessage = 'deploy this object';
        request.previewJson = 'DEPLOYED';
        
        Test.startTest();
        List<AgentforceObjectPreview.ObjectPreviewResponse> responses = 
            AgentforceObjectPreview.createObjectPreview(new List<AgentforceObjectPreview.ObjectPreviewRequest>{request});
        Test.stopTest();
        
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].responseMessage.contains('already deployed'));
    }
    
    @IsTest
    static void testModificationRequest() {
        AgentforceObjectPreview.ObjectPreviewRequest request = new AgentforceObjectPreview.ObjectPreviewRequest();
        request.userMessage = 'Add email field';
        request.previewJson = '{"objectName":"Contact","description":"Contact object","fields":[]}';
        
        Test.startTest();
        List<AgentforceObjectPreview.ObjectPreviewResponse> responses = 
            AgentforceObjectPreview.createObjectPreview(new List<AgentforceObjectPreview.ObjectPreviewRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].previewJson);
    }
}