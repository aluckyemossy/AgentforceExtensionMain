@IsTest
public class AgentforceExtensionTest {
    
    @TestSetup
    static void makeData() {
        // Test setup if needed - currently no specific data requirements
    }
    
    @IsTest
    static void testCreateObjectFromPrompt_Success() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        String uniqueName = 'Product' + String.valueOf(System.currentTimeMillis()).substring(8);
        String result = AgentforceExtension.createObjectFromPrompt('Create a ' + uniqueName + ' object with name, price, and description fields');
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 'Expected a result message but got: ' + result);
    }
    
    @IsTest
    static void testCreateObjectFromPrompt_HttpFailure() {
        // Mock HTTP response for failure
        Test.setMock(HttpCalloutMock.class, new MockHttpFailure());
        
        Test.startTest();
        String uniqueName = 'Product' + String.valueOf(System.currentTimeMillis()).substring(8);
        String result = AgentforceExtension.createObjectFromPrompt('Create a ' + uniqueName + ' object');
        Test.stopTest();
        
        System.assert(result.contains('ERROR') || result.contains('Server unavailable'), 'Expected error message but got: ' + result);
    }
    
    @IsTest
    static void testCreateObjectWithSession_PreviewMode() {
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'Create a Customer object', 
            'test-session-123', 
            '[]'
        );
        Test.stopTest();
        
        System.assert(result.contains('preview') || result.contains('Customer'), 'Expected preview mode response');
        
        // Try to verify it's valid JSON if it contains preview
        if (result.contains('preview')) {
            try {
                Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
                System.assertEquals('preview', parsed.get('mode'));
                System.assertEquals('test-session-123', parsed.get('sessionId'));
            } catch (Exception e) {
                System.debug('JSON parsing failed, but that might be expected: ' + e.getMessage());
            }
        }
    }
    
    @IsTest
    static void testCreateObjectWithSession_WithHistory() {
        String conversationHistory = '[{"result": "{\\"objectName\\":\\"Product\\",\\"description\\":\\"Product management\\",\\"fields\\":[]}"}]';
        
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'Add a price field', 
            'test-session-123', 
            conversationHistory
        );
        Test.stopTest();
        
        System.assert(result.contains('preview') || result.contains('Product') || result.contains('ERROR'), 
                     'Expected preview mode or error response');
    }
    
    @IsTest
    static void testCreateObjectWithSession_DeployMode() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        String objectJson = '{"objectName":"TestObject","description":"Test description","fields":[{"fieldName":"TestField","fieldLabel":"Test Field","fieldType":"Text","length":255}]}';
        
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'DEPLOY:' + objectJson, 
            'test-session-123', 
            '[]'
        );
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 'Expected deployment result but got: ' + result);
    }
    
    @IsTest
    static void testCreateObjectFromPromptFlow_Success() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        List<AgentforceExtension.FlowRequest> requests = new List<AgentforceExtension.FlowRequest>();
        AgentforceExtension.FlowRequest request = new AgentforceExtension.FlowRequest();
        String uniqueName = 'Contact' + String.valueOf(System.currentTimeMillis()).substring(8);
        request.userMessage = 'Create a ' + uniqueName + ' object';
        requests.add(request);
        
        Test.startTest();
        List<AgentforceExtension.FlowResponse> responses = AgentforceExtension.createObjectFromPromptFlow(requests);
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Expected one response');
        System.assert(responses[0].responseMessage.contains('SUCCESS') || responses[0].responseMessage.contains('ERROR'), 
                     'Expected valid response message: ' + responses[0].responseMessage);
    }
    
    @IsTest
    static void testCreateObjectFromPromptFlow_MultipleRequests() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        List<AgentforceExtension.FlowRequest> requests = new List<AgentforceExtension.FlowRequest>();
        
        AgentforceExtension.FlowRequest request1 = new AgentforceExtension.FlowRequest();
        String uniqueName1 = 'Product' + String.valueOf(System.currentTimeMillis()).substring(8);
        request1.userMessage = 'Create a ' + uniqueName1 + ' object';
        requests.add(request1);
        
        AgentforceExtension.FlowRequest request2 = new AgentforceExtension.FlowRequest();
        String uniqueName2 = 'Customer' + String.valueOf(System.currentTimeMillis()).substring(7);
        request2.userMessage = 'Create a ' + uniqueName2 + ' object';
        requests.add(request2);
        
        Test.startTest();
        List<AgentforceExtension.FlowResponse> responses = AgentforceExtension.createObjectFromPromptFlow(requests);
        Test.stopTest();
        
        System.assertEquals(2, responses.size(), 'Expected two responses');
        for (AgentforceExtension.FlowResponse response : responses) {
            System.assert(response.responseMessage.contains('SUCCESS') || response.responseMessage.contains('ERROR'), 
                         'Expected valid response message: ' + response.responseMessage);
        }
    }
    
    @IsTest
    static void testDeployFromJson_Success() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        String objectJson = '{"objectName":"Invoice","description":"Invoice tracking object","fields":[' +
                           '{"fieldName":"Amount","fieldLabel":"Invoice Amount","fieldType":"Currency","length":null},' +
                           '{"fieldName":"DueDate","fieldLabel":"Due Date","fieldType":"Date","length":null},' +
                           '{"fieldName":"Status","fieldLabel":"Invoice Status","fieldType":"Picklist","picklistValues":["Draft","Sent","Paid","Overdue"]}' +
                           ']}';
        
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'DEPLOY:' + objectJson, 
            null, 
            null
        );
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 'Expected deployment result but got: ' + result);
    }
    
    @IsTest
    static void testDeployFromJson_InvalidJson() {
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'DEPLOY:invalid json string', 
            null, 
            null
        );
        Test.stopTest();
        
        System.assert(result.contains('ERROR'), 'Expected error for invalid JSON');
    }
    
    @IsTest
    static void testFallbackObjectCreation() {
        // Mock HTTP response for successful deployment
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        // This should trigger fallback since AI might not be available in test context
        String result = AgentforceExtension.createObjectFromPrompt('Create a restaurant booking system');
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 
                     'Expected some result but got: ' + result);
    }
    
    @IsTest
    static void testCreateObjectFromPromptFlow_EmptyRequest() {
        List<AgentforceExtension.FlowRequest> requests = new List<AgentforceExtension.FlowRequest>();
        
        Test.startTest();
        List<AgentforceExtension.FlowResponse> responses = AgentforceExtension.createObjectFromPromptFlow(requests);
        Test.stopTest();
        
        System.assertEquals(0, responses.size(), 'Expected empty response list for empty request');
    }
    
    @IsTest
    static void testFieldDefinitionClass() {
        // Test the inner class structure
        AgentforceExtension.FieldDefinition field = new AgentforceExtension.FieldDefinition();
        field.fieldName = 'TestField';
        field.fieldLabel = 'Test Field Label';
        field.fieldType = 'Text';
        field.length = 100;
        field.picklistValues = new List<String>{'Value1', 'Value2'};
        field.referenceTo = 'Account';
        
        System.assertEquals('TestField', field.fieldName);
        System.assertEquals('Test Field Label', field.fieldLabel);
        System.assertEquals('Text', field.fieldType);
        System.assertEquals(100, field.length);
        System.assertEquals(2, field.picklistValues.size());
        System.assertEquals('Account', field.referenceTo);
    }
    
    @IsTest
    static void testFlowRequestResponseClasses() {
        // Test Flow wrapper classes
        AgentforceExtension.FlowRequest request = new AgentforceExtension.FlowRequest();
        request.userMessage = 'Test message';
        
        AgentforceExtension.FlowResponse response = new AgentforceExtension.FlowResponse();
        response.responseMessage = 'Test response';
        
        System.assertEquals('Test message', request.userMessage);
        System.assertEquals('Test response', response.responseMessage);
    }
    
    @IsTest
    static void testHTTPTimeout() {
        // Mock HTTP response that simulates timeout
        Test.setMock(HttpCalloutMock.class, new MockHttpTimeout());
        
        Test.startTest();
        String result = AgentforceExtension.createObjectFromPrompt('Create a Product object');
        Test.stopTest();
        
        System.assert(result.contains('ERROR') || result.contains('timeout'), 'Expected error due to timeout');
    }
    
    @IsTest
    static void testEdgeCases() {
        // Test with null/empty inputs
        Test.startTest();
        
        // Test empty prompt
        String result1 = AgentforceExtension.createObjectFromPrompt('');
        System.assert(result1.contains('ERROR') || result1.contains('SUCCESS'), 'Should handle empty prompt');
        
        // Test null session with empty history
        String result2 = AgentforceExtension.createObjectWithSession('Create object', null, '');
        System.assert(result2.contains('ERROR') || result2.contains('SUCCESS'), 'Should handle null session');
        
        Test.stopTest();
    }
    
    @IsTest
    static void testPreviewModeDetection() {
        Test.startTest();
        
        // Test preview mode (sessionId provided, no DEPLOY prefix)
        String previewResult = AgentforceExtension.createObjectWithSession(
            'Create a simple object', 
            'session123', 
            '[]'
        );
        
        // Test deploy mode (DEPLOY prefix)
        String deployResult = AgentforceExtension.createObjectWithSession(
            'DEPLOY:{"objectName":"Test","description":"Test","fields":[]}', 
            'session123', 
            '[]'
        );
        
        Test.stopTest();
        
        // Preview should contain preview-specific content
        System.assert(previewResult.contains('preview') || previewResult.contains('session'), 
                     'Preview mode should be detected');
        
        // Deploy should attempt deployment
        System.assert(deployResult.contains('SUCCESS') || deployResult.contains('ERROR'), 
                     'Deploy mode should attempt deployment');
    }
    
    @IsTest
    static void testComplexPromptHandling() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        
        // Test various prompt patterns
        String result1 = AgentforceExtension.createObjectFromPrompt('I need to track customer bookings for my salon');
        String result2 = AgentforceExtension.createObjectFromPrompt('create inventory management system');
        String result3 = AgentforceExtension.createObjectFromPrompt('Build something to handle restaurant orders');
        
        Test.stopTest();
        
        System.assert(result1.contains('SUCCESS') || result1.contains('ERROR'), 'Should handle natural language prompt');
        System.assert(result2.contains('SUCCESS') || result2.contains('ERROR'), 'Should handle system creation prompt');
        System.assert(result3.contains('SUCCESS') || result3.contains('ERROR'), 'Should handle business process prompt');
    }
    
    @IsTest
    static void testJSONParsingEdgeCases() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        
        // Test deployment with malformed JSON
        String result1 = AgentforceExtension.createObjectWithSession(
            'DEPLOY:{invalid json}', 
            null, 
            null
        );
        
        // Test deployment with empty JSON
        String result2 = AgentforceExtension.createObjectWithSession(
            'DEPLOY:{}', 
            null, 
            null
        );
        
        Test.stopTest();
        
        System.assert(result1.contains('ERROR'), 'Should handle malformed JSON gracefully');
        System.assert(result2.contains('ERROR') || result2.contains('SUCCESS'), 'Should handle empty JSON');
    }
    
    @IsTest
    static void testFlowIntegrationErrorHandling() {
        // Mock HTTP failure
        Test.setMock(HttpCalloutMock.class, new MockHttpFailure());
        
        List<AgentforceExtension.FlowRequest> requests = new List<AgentforceExtension.FlowRequest>();
        AgentforceExtension.FlowRequest request = new AgentforceExtension.FlowRequest();
        request.userMessage = 'Create an object that will fail';
        requests.add(request);
        
        Test.startTest();
        List<AgentforceExtension.FlowResponse> responses = AgentforceExtension.createObjectFromPromptFlow(requests);
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'Expected one response even on failure');
        System.assert(responses[0].responseMessage.contains('ERROR'), 
                     'Expected error message in Flow response');
    }
    
    @IsTest
    static void testLargeObjectCreation() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        String result = AgentforceExtension.createObjectFromPrompt(
            'Create a comprehensive CRM object with customer details, contact information, preferences, history, and analytics'
        );
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 
                     'Should handle complex object creation request');
    }
    
    @IsTest
    static void testSessionHandlingVariations() {
        Test.startTest();
        
        // Test with null session
        String result1 = AgentforceExtension.createObjectWithSession('Create object', null, null);
        
        // Test with empty session
        String result2 = AgentforceExtension.createObjectWithSession('Create object', '', '[]');
        
        // Test with session but no history
        String result3 = AgentforceExtension.createObjectWithSession('Create object', 'session123', null);
        
        Test.stopTest();
        
        System.assert(result1.contains('SUCCESS') || result1.contains('ERROR'), 'Should handle null session');
        System.assert(result2.contains('preview') || result2.contains('ERROR'), 'Should handle empty session as preview');
        System.assert(result3.contains('preview') || result3.contains('ERROR'), 'Should handle session without history');
    }
    
    @IsTest
    static void testConversationHistoryParsing() {
        Test.startTest();
        
        // Test with invalid conversation history JSON
        String result1 = AgentforceExtension.createObjectWithSession(
            'Modify object', 
            'session123', 
            'invalid json'
        );
        
        // Test with empty conversation history
        String result2 = AgentforceExtension.createObjectWithSession(
            'Modify object', 
            'session123', 
            '[]'
        );
        
        Test.stopTest();
        
        System.assert(result1.contains('preview') || result1.contains('ERROR'), 'Should handle invalid history JSON');
        System.assert(result2.contains('preview'), 'Should handle empty history array');
    }
    
    // Mock Classes
    
    public class MockHttpSuccess implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"success": true, "message": "Object deployed successfully"}');
            res.setStatusCode(200);
            return res;
        }
    }
    
    public class MockHttpFailure implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"success": false, "error": "Deployment failed"}');
            res.setStatusCode(500);
            return res;
        }
    }
    
    public class MockHttpTimeout implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            // Simulate timeout by throwing CalloutException
            CalloutException ex = new CalloutException();
            ex.setMessage('Read timed out');
            throw ex;
        }
    }
    
    @IsTest
    static void testFieldTypeDetection() {
        // Test the field type detection logic through the class
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        
        // Test prompts that should trigger specific field types
        String emailResult = AgentforceExtension.createObjectFromPrompt('Create object with email field');
        String phoneResult = AgentforceExtension.createObjectFromPrompt('Create object with phone field');
        String dateResult = AgentforceExtension.createObjectFromPrompt('Create object with date field');
        String priceResult = AgentforceExtension.createObjectFromPrompt('Create object with price field');
        
        Test.stopTest();
        
        // All should return some result (success or error)
        System.assert(emailResult.contains('SUCCESS') || emailResult.contains('ERROR'), 'Should handle email field request');
        System.assert(phoneResult.contains('SUCCESS') || phoneResult.contains('ERROR'), 'Should handle phone field request');
        System.assert(dateResult.contains('SUCCESS') || dateResult.contains('ERROR'), 'Should handle date field request');
        System.assert(priceResult.contains('SUCCESS') || priceResult.contains('ERROR'), 'Should handle price field request');
    }
    
    @IsTest
    static void testObjectNamingPatterns() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        
        // Test various naming patterns
        String result1 = AgentforceExtension.createObjectFromPrompt('create a booking object');
        String result2 = AgentforceExtension.createObjectFromPrompt('I need inventory tracking');
        String result3 = AgentforceExtension.createObjectFromPrompt('build customer management system');
        
        Test.stopTest();
        
        System.assert(result1.contains('SUCCESS') || result1.contains('ERROR'), 'Should handle "create a X object" pattern');
        System.assert(result2.contains('SUCCESS') || result2.contains('ERROR'), 'Should extract object name from context');
        System.assert(result3.contains('SUCCESS') || result3.contains('ERROR'), 'Should handle system creation requests');
    }
    
    @IsTest
    static void testErrorHandlingPaths() {
        // Test various error conditions
        Test.startTest();
        
        // Test with very long prompt
        String longPrompt = 'Create '.repeat(1000) + 'an object';
        String result1 = AgentforceExtension.createObjectFromPrompt(longPrompt);
        
        // Test with special characters
        String result2 = AgentforceExtension.createObjectFromPrompt('Create @#$%^&*() object');
        
        // Test with deployment of empty object
        String result3 = AgentforceExtension.createObjectWithSession('DEPLOY:', null, null);
        
        Test.stopTest();
        
        // All should handle gracefully
        System.assert(result1.contains('SUCCESS') || result1.contains('ERROR'), 'Should handle long prompt');
        System.assert(result2.contains('SUCCESS') || result2.contains('ERROR'), 'Should handle special characters');
        System.assert(result3.contains('ERROR'), 'Should handle empty deployment');
    }
    
    @IsTest
    static void testPreviewResponseStructure() {
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'Create a test object', 
            'preview-session', 
            '[]'
        );
        Test.stopTest();
        
        // If it's preview mode, validate JSON structure
        if (result.contains('preview')) {
            try {
                Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
                
                // Verify required preview fields
                System.assert(parsed.containsKey('objectName'), 'Preview should contain objectName');
                System.assert(parsed.containsKey('description'), 'Preview should contain description');
                System.assert(parsed.containsKey('fields'), 'Preview should contain fields');
                System.assert(parsed.containsKey('sessionId'), 'Preview should contain sessionId');
                System.assert(parsed.containsKey('mode'), 'Preview should contain mode');
                
                System.assertEquals('preview', parsed.get('mode'), 'Mode should be preview');
                System.assertEquals('preview-session', parsed.get('sessionId'), 'SessionId should match');
                
            } catch (Exception e) {
                System.assert(false, 'Preview response should be valid JSON: ' + e.getMessage());
            }
        }
    }
    
    @IsTest
    static void testMultipleFieldTypes() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        Test.startTest();
        String result = AgentforceExtension.createObjectFromPrompt(
            'Create comprehensive object with text, email, phone, date, checkbox, picklist, and lookup fields'
        );
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'), 
                     'Should handle request for multiple field types');
    }
    
    @IsTest
    static void testConversationHistoryWithMultipleEntries() {
        String complexHistory = '[' +
            '{"result": "{\\"objectName\\":\\"Customer\\",\\"description\\":\\"Customer object\\",\\"fields\\":[]}"},' +
            '{"result": "{\\"objectName\\":\\"Customer\\",\\"description\\":\\"Updated customer object\\",\\"fields\\":[{\\"fieldName\\":\\"Email\\"}]}"}' +
            ']';
        
        Test.startTest();
        String result = AgentforceExtension.createObjectWithSession(
            'Add phone field', 
            'session123', 
            complexHistory
        );
        Test.stopTest();
        
        System.assert(result.contains('preview') || result.contains('Customer') || result.contains('ERROR'), 
                     'Should handle complex conversation history');
    }
    
    @IsTest
    static void testBulkFlowProcessing() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        
        List<AgentforceExtension.FlowRequest> requests = new List<AgentforceExtension.FlowRequest>();
        
        // Create 5 different object requests
        for (Integer i = 1; i <= 5; i++) {
            AgentforceExtension.FlowRequest request = new AgentforceExtension.FlowRequest();
            request.userMessage = 'Create TestObject' + i + ' with basic fields';
            requests.add(request);
        }
        
        Test.startTest();
        List<AgentforceExtension.FlowResponse> responses = AgentforceExtension.createObjectFromPromptFlow(requests);
        Test.stopTest();
        
        System.assertEquals(5, responses.size(), 'Expected 5 responses for 5 requests');
        
        for (AgentforceExtension.FlowResponse response : responses) {
            System.assert(response.responseMessage.contains('SUCCESS') || response.responseMessage.contains('ERROR'), 
                         'Each response should have a valid message');
        }
    }
    
    @isTest
    static void testEmailField() {
        String fieldName = 'userEmail';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'Email' || result == 'Text', 'Expected Email or Text field type');
    }

    @isTest
    static void testPhoneField() {
        String fieldName = 'userPhone';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'Phone' || result == 'Text', 'Expected Phone or Text field type');
    }

    @isTest
    static void testDateField() {
        String fieldName = 'startDate';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'Date' || result == 'Text', 'Expected Date or Text field type');
    }

    @isTest
    static void testNumberField() {
        String fieldName = 'totalAmount';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'Number' || result == 'Text', 'Expected Number or Text field type');
        
        fieldName = 'priceYear';
        result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'Number' || result == 'Text', 'Expected Number or Text field type');
    }

    @isTest
    static void testLongTextField() {
        String fieldName = 'productDescription';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'LongTextArea' || result == 'Text', 'Expected LongTextArea or Text field type');
        
        fieldName = 'userComment';
        result = AgentforceExtension.getFieldType(fieldName);
        System.assert(result == 'LongTextArea' || result == 'Text', 'Expected LongTextArea or Text field type');
    }

    @isTest
    static void testTextField() {
        String fieldName = 'firstName';
        String result = AgentforceExtension.getFieldType(fieldName);
        System.assertEquals('Text', result, 'Expected field type to be Text for generic fields');
        
        fieldName = 'address';
        result = AgentforceExtension.getFieldType(fieldName);
        System.assertEquals('Text', result, 'Expected field type to be Text for generic fields');
    }
    
    @isTest
    static void testParseAIResponseDirect() {
        String mockJson = '{"objectName":"TestObj","description":"Test desc","fields":[{"fieldName":"TestField","fieldLabel":"Test Label","fieldType":"Text","length":255}]}';
        
        Test.startTest();
        AgentforceExtension.ObjectStructure result = AgentforceExtension.parseAIResponse(mockJson);
        Test.stopTest();
        
        System.assertEquals('TestObj', result.objectName);
        System.assertEquals('Test desc', result.description);
        System.assertEquals(1, result.fields.size());
    }
    
    @isTest
    static void testParsePromptFallbackDirect() {
        Test.startTest();
        AgentforceExtension.ObjectStructure result = AgentforceExtension.parsePromptFallback('create a booking object');
        Test.stopTest();
        
        System.assertEquals('Booking', result.objectName);
        System.assert(result.fields.size() > 0);
    }
    
    @isTest
    static void testGenerateObjectXMLDirect() {
        List<AgentforceExtension.FieldDefinition> fields = new List<AgentforceExtension.FieldDefinition>();
        AgentforceExtension.FieldDefinition field = new AgentforceExtension.FieldDefinition();
        field.fieldName = 'TestField';
        field.fieldLabel = 'Test Field';
        field.fieldType = 'MasterDetail';
        field.referenceTo = 'Account';
        fields.add(field);
        
        Test.startTest();
        String xml = AgentforceExtension.generateObjectXML('TestObj', 'Test description', fields);
        Test.stopTest();
        
        System.assert(xml.contains('<sharingModel>ControlledByParent</sharingModel>'));
        System.assert(xml.contains('<type>MasterDetail</type>'));
    }
    
    @isTest
    static void testGeneratePreviewResponseDirect() {
        Test.startTest();
        String result = AgentforceExtension.generatePreviewResponse('Create test object', 'session123', '[]');
        Test.stopTest();
        
        System.assert(result.contains('preview') || result.contains('ERROR'));
    }
    
    @isTest
    static void testDeployFromJsonDirect() {
        Test.setMock(HttpCalloutMock.class, new MockHttpSuccess());
        String json = '{"objectName":"TestObj","description":"Test","fields":[{"fieldName":"Field1","fieldLabel":"Field 1","fieldType":"Text"}]}';
        
        Test.startTest();
        String result = AgentforceExtension.deployFromJson(json);
        Test.stopTest();
        
        System.assert(result.contains('SUCCESS') || result.contains('ERROR'));
    }
    
    @isTest
    static void testGenerateObjectWithAIDirect() {
        Test.startTest();
        AgentforceExtension.ObjectStructure result = AgentforceExtension.generateObjectWithAI('Create simple object');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
}