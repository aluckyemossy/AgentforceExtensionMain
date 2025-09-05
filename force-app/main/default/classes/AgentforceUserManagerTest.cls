@IsTest
public class AgentforceUserManagerTest {
    
    @TestSetup
    static void setup() {
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com.test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert testUser;
        
        PermissionSet ps = new PermissionSet(
            Name = 'Test_Permission',
            Label = 'Test Permission'
        );
        insert ps;
    }
    
    @IsTest
    static void testGetActiveUsers() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'get active users';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
        System.assert(responses[0].result.contains('Active Users'));
    }
    
    @IsTest
    static void testCreatePermissionSet() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'create permission set';
        request.permissionSetName = 'New_Test_Permission';
        request.description = 'Test description';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
        System.assert(responses[0].result.contains('SUCCESS'));
    }
    
    @IsTest
    static void testAssignPermissionSet() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'assign permission to user';
        request.userId = testUser.Id;
        request.permissionSetName = 'Test_Permission';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
    }
    
    @IsTest
    static void testGetUserPermissions() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'get user permissions';
        request.userId = testUser.Id;
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
        System.assert(responses[0].result.contains('Permission Sets'));
    }
    
    @IsTest
    static void testDeleteCustomObject() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'delete custom object';
        request.objectName = 'NonExistent__c';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('ERROR'));
    }
    
    @IsTest
    static void testUnknownOperation() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'unknown operation';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('Unknown operation'));
    }
    
    @IsTest
    static void testExceptionHandling() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = null;
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('ERROR:'));
    }
    
    @IsTest
    static void testRemovePermissionSet() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Test_Permission' LIMIT 1];
        
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = testUser.Id;
        psa.PermissionSetId = ps.Id;
        insert psa;
        
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'remove permission from user';
        request.userId = testUser.Id;
        request.permissionSetName = 'Test_Permission';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(true, responses[0].success);
    }
    
    @IsTest
    static void testDeletePermissionSet() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'delete permission set';
        request.permissionSetName = 'Test_Permission';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(true, responses[0].success);
    }
    
    @IsTest
    static void testCreateUser() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'create user';
        request.firstName = 'New';
        request.lastName = 'TestUser';
        request.email = 'newuser' + DateTime.now().getTime() + '@test.com';
        request.profileName = 'Standard User';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(true, responses[0].success);
    }
    
    @IsTest
    static void testParseWithAIFallback() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'assign Custom_Admin permission set to John Smith user';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].result);
    }
    
    @IsTest
    static void testAssignPermissionSetDirect() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        Test.startTest();
        String result = AgentforceUserManager.assignPermissionSet(testUser.Id, 'Test_Permission');
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS'));
    }
    
    @IsTest
    static void testRemovePermissionFromUserDirect() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Test_Permission' LIMIT 1];
        
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = testUser.Id;
        psa.PermissionSetId = ps.Id;
        insert psa;
        
        Test.startTest();
        String result = AgentforceUserManager.removePermissionFromUser(testUser.Id, 'Test_Permission');
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS'));
    }
    
    @IsTest
    static void testRemoveNonExistentPermission() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        Test.startTest();
        String result = AgentforceUserManager.removePermissionFromUser(testUser.Id, 'Test_Permission');
        Test.stopTest();
        
        System.assert(result.contains('ERROR: Permission Set not assigned'));
    }
    
    @IsTest
    static void testAssignNonExistentPermissionSet() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        Test.startTest();
        String result = AgentforceUserManager.assignPermissionSet(testUser.Id, 'NonExistent_Permission');
        Test.stopTest();
        
        System.assert(result.contains('ERROR'));
    }
    
    @IsTest
    static void testParseWithAIDirect() {
        Test.startTest();
        AgentforceUserManager.ParsedRequest result = AgentforceUserManager.parseWithAI('assign permission to user');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertNotEquals(null, result.operation);
    }
    
    @IsTest
    static void testGetUserIdByNameDirect() {
        User testUser = [SELECT Id, Name FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        
        Test.startTest();
        String result = AgentforceUserManager.getUserIdByName(testUser.Name);
        Test.stopTest();
        
        System.assertEquals(testUser.Id, result);
    }
    
    @IsTest
    static void testGetUserIdByNameNotFound() {
        Test.startTest();
        String result = AgentforceUserManager.getUserIdByName('NonExistent User');
        Test.stopTest();
        
        System.assertEquals(null, result);
    }
    
    @IsTest
    static void testParseWithAISuccess() {
        // Create a request that will trigger AI parsing with a complex natural language command
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'Please assign the Custom_Admin_Permission permission set to user John Smith and also create a new permission set called Marketing_Access with description for marketing team';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].result);
    }
    
    @IsTest
    static void testComplexNaturalLanguageOperations() {
        List<AgentforceUserManager.UserManagementRequest> requests = new List<AgentforceUserManager.UserManagementRequest>();
        
        // Test various natural language patterns that should trigger AI parsing
        AgentforceUserManager.UserManagementRequest req1 = new AgentforceUserManager.UserManagementRequest();
        req1.operation = 'I need to assign Sales_Manager permission to Sarah Johnson';
        requests.add(req1);
        
        AgentforceUserManager.UserManagementRequest req2 = new AgentforceUserManager.UserManagementRequest();
        req2.operation = 'Remove Marketing_Access from user Mike Davis';
        requests.add(req2);
        
        AgentforceUserManager.UserManagementRequest req3 = new AgentforceUserManager.UserManagementRequest();
        req3.operation = 'Create new user Jane Doe with email jane.doe@company.com using Standard User profile';
        requests.add(req3);
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = AgentforceUserManager.handleUserOperations(requests);
        Test.stopTest();
        
        System.assertEquals(3, responses.size());
        for (AgentforceUserManager.UserManagementResponse response : responses) {
            System.assertNotEquals(null, response.result);
        }
    }
    
    @IsTest
    static void testCreateUserWithEmailCleanup() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'create user';
        request.firstName = 'Email';
        request.lastName = 'TestUser';
        request.email = 'mailto:emailtest' + DateTime.now().getTime() + '@test.com';
        request.profileName = 'Chatter Free User';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
        System.assert(responses[0].result.contains('SUCCESS'));
    }
    
    @IsTest
    static void testCreateUserWithMissingFields() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'create user';
        request.firstName = '';
        request.lastName = 'TestUser';
        request.email = 'test@example.com';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('required'));
    }
    
    @IsTest
    static void testCreateUserWithFallbackProfile() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'create user';
        request.firstName = 'Fallback';
        request.lastName = 'TestUser';
        request.email = 'fallback' + DateTime.now().getTime() + '@test.com';
        request.profileName = 'NonExistentProfile';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertNotEquals(null, responses[0].result);
    }
    
    @IsTest
    static void testDeleteNonExistentPermissionSet() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'delete permission set';
        request.permissionSetName = 'NonExistent_Permission';
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('ERROR'));
    }
    
    @IsTest
    static void testGetUserPermissionsWithNullUserId() {
        AgentforceUserManager.UserManagementRequest request = new AgentforceUserManager.UserManagementRequest();
        request.operation = 'get user permissions';
        request.userId = null;
        
        Test.startTest();
        List<AgentforceUserManager.UserManagementResponse> responses = 
            AgentforceUserManager.handleUserOperations(new List<AgentforceUserManager.UserManagementRequest>{request});
        Test.stopTest();
        
        System.assertEquals(1, responses.size());
        System.assertEquals(false, responses[0].success);
        System.assert(responses[0].result.contains('ERROR'));
    }
}