@IsTest
public class AgentforceObjectDeployTest {
    
    @IsTest
    static void testDeployObjectSuccess() {
        AgentforceObjectDeploy.DeployRequest request = new AgentforceObjectDeploy.DeployRequest();
        request.previewJson = '{"objectName":"Test","description":"Test object","fields":[]}';
        
        Test.startTest();
        List<AgentforceObjectDeploy.DeployResponse> responses = 
            AgentforceObjectDeploy.deployObject(new List<AgentforceObjectDeploy.DeployRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].deployResult);
        System.assertNotEquals(null, responses[0].success);
    }
    
    @IsTest
    static void testDeployObjectError() {
        AgentforceObjectDeploy.DeployRequest request = new AgentforceObjectDeploy.DeployRequest();
        request.previewJson = 'invalid json';
        
        Test.startTest();
        List<AgentforceObjectDeploy.DeployResponse> responses = 
            AgentforceObjectDeploy.deployObject(new List<AgentforceObjectDeploy.DeployRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
    }
    
    @IsTest
    static void testMultipleRequests() {
        AgentforceObjectDeploy.DeployRequest request1 = new AgentforceObjectDeploy.DeployRequest();
        request1.previewJson = '{"objectName":"Test1","description":"Test object 1","fields":[]}';
        
        AgentforceObjectDeploy.DeployRequest request2 = new AgentforceObjectDeploy.DeployRequest();
        request2.previewJson = '{"objectName":"Test2","description":"Test object 2","fields":[]}';
        
        Test.startTest();
        List<AgentforceObjectDeploy.DeployResponse> responses = 
            AgentforceObjectDeploy.deployObject(new List<AgentforceObjectDeploy.DeployRequest>{request1, request2});
        Test.stopTest();
        
        System.assertEquals(2, responses.size());
    }
}