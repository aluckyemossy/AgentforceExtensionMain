public with sharing class AgentforceExtension {
    
    @AuraEnabled
    public static String createObjectFromPrompt(String prompt) {
        return createObjectFromPromptInternal(prompt, null, null);
    }
    
    @AuraEnabled
    public static String createObjectWithSession(String prompt, String sessionId, String conversationHistory) {
        return createObjectFromPromptInternal(prompt, sessionId, conversationHistory);
    }
    
    @InvocableMethod(label='Create Object From Prompt' description='Creates Salesforce object from AI prompt for Flow integration')
    public static List<FlowResponse> createObjectFromPromptFlow(List<FlowRequest> requests) {
        List<FlowResponse> responses = new List<FlowResponse>();
        for (FlowRequest request : requests) {
            FlowResponse response = new FlowResponse();
            response.responseMessage = createObjectFromPromptInternal(request.userMessage, null, null);
            responses.add(response);
        }
        return responses;
    }
    
    private static String createObjectFromPromptInternal(String prompt, String sessionId, String conversationHistory) {
        // Check if this is a preview request (not deployment)
        Boolean isPreviewMode = sessionId != null && !prompt.startsWith('DEPLOY:');
        
        System.debug('Preview Mode: ' + isPreviewMode + ', SessionId: ' + sessionId + ', Prompt: ' + prompt);
        
        if (isPreviewMode) {
            return generatePreviewResponse(prompt, sessionId, conversationHistory);
        }
        
        // Handle DEPLOY requests
        if (prompt.startsWith('DEPLOY:')) {
            String objectJson = prompt.substring(7); // Remove 'DEPLOY:' prefix
            return deployFromJson(objectJson);
        }
        try {
            // Use AI to generate object structure
            ObjectStructure objStructure = generateObjectWithAI(prompt);
            if (objStructure == null) {
                return 'ERROR: AI could not generate object from prompt';
            }
            
            String objectXML = generateObjectXML(objStructure.objectName, objStructure.description, objStructure.fields);
            
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://quikitaiwahinno.quikit.ai/deploy');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(120000);
            
            Map<String, Object> payload = new Map<String, Object>{
                'xml' => objectXML,
                'type' => 'CustomObject',
                'objectApiName' => objStructure.objectName + '__c',
                'sessionId' => UserInfo.getSessionId(),
                'instanceUrl' => URL.getOrgDomainUrl().toExternalForm(),
                'orgId' => UserInfo.getOrganizationId()
            };
            
            req.setBody(JSON.serialize(payload));
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() == 200) {
                Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Boolean success = (Boolean) result.get('success');
                return success ? 'SUCCESS: AI-Generated Object "' + objStructure.objectName + '__c" created!' : 'ERROR: ' + result.get('error');
            }
            
            return 'ERROR: Server unavailable';
        } catch (Exception e) {
            return 'ERROR: ' + e.getMessage();
        }
    }
    
    @TestVisible
    private static ObjectStructure generateObjectWithAI(String prompt) {
        System.debug('AI GENERATION: Starting with prompt - ' + prompt);
        try {
            // Create AI request
            aiplatform.ModelsAPI.createGenerations_Request request = new aiplatform.ModelsAPI.createGenerations_Request();
            request.modelName = 'sfdc_ai__DefaultOpenAIGPT4OmniMini';
            System.debug('AI GENERATION: Using model - ' + request.modelName);
            
            aiplatform.ModelsAPI_GenerationRequest requestBody = new aiplatform.ModelsAPI_GenerationRequest();
            request.body = requestBody;
            
            // Enhanced prompt - check if this is a modification request
            String aiPrompt;
            if (prompt.contains('Current object structure:')) {
                // This is a modification request - emphasize keeping existing object
                aiPrompt = 'You are a Salesforce metadata expert. ' + prompt + '\n\n' +
                          'CRITICAL: This is a MODIFICATION request. You MUST:\n' +
                          '• Keep the SAME object name from the current structure\n' +
                          '• Keep the SAME description from the current structure\n' +
                          '• Apply ONLY the requested changes to fields\n' +
                          '• Do NOT create a new object\n' +
                          '• Return the MODIFIED version of the existing object\n\n' +
                          'Return ONLY this JSON structure: ' +
                          '{"objectName":"ExistingObjectName","description":"Existing description","fields":[...]}\n\n' +
                          'Return only valid JSON, no markdown or explanations.';
            } else {
                // This is a new object creation request
                aiPrompt = 'You are a Salesforce metadata expert. Analyze this business requirement: "' + prompt + '" ' +
                          'and generate a complete custom object with relevant fields for ANY business scenario. ' +
                          'Return ONLY this JSON structure: ' +
                          '{"objectName":"ObjectName","description":"Business description","fields":[' +
                          '{"fieldName":"FieldName","fieldLabel":"Field Label","fieldType":"Text","length":255}]}\n\n' +
                          'RULES:\n' +
                          '• Object name: singular, PascalCase (Product, SalonBooking, InventoryItem, etc.)\n' +
                          '• Generate 4-6 fields that make business sense for the scenario\n' +
                          '• NEVER include: Name, Owner, CreatedBy, LastModifiedBy, Id, CreatedDate, LastModifiedDate\n' +
                          '• Field types: Text, Number, Email, Phone, Date, DateTime, Checkbox, LongTextArea, Picklist, MultiselectPicklist, Lookup, MasterDetail, Currency, Percent, Url, Time, TextArea\n' +
                          '• For Picklist: add "picklistValues":["Value1","Value2","Value3"] with relevant options\n' +
                          '• For Lookup/MasterDetail: add "referenceTo" with CORRECT naming:\n' +
                          '  - Standard objects: "Account", "Contact", "User", "Opportunity", "Case", "Lead"\n' +
                          '  - Custom objects: ALWAYS add __c suffix: "Zoo__c", "Product__c", "Supplier__c"\n' +
                          '  - When in doubt, use "Account" as safe fallback\n' +
                          '• Think about what fields this business object actually needs\n' +
                          '• Examples: Salon→ClientName,ServiceType,AppointmentDate; Restaurant→TableNumber,MenuItems,OrderTotal\n\n' +
                          'Return only valid JSON, no markdown or explanations.';
            }
            
            requestBody.prompt = aiPrompt;
            
            // Make AI request
            System.debug('AI GENERATION: Making API call...');
            aiplatform.ModelsAPI modelsAPI = new aiplatform.ModelsAPI();
            aiplatform.ModelsAPI.createGenerations_Response response = modelsAPI.createGenerations(request);
            System.debug('AI GENERATION: API call completed successfully');
            
            String aiResponse = response.Code200.generation.generatedText;
            System.debug('AI SUCCESS: Raw response - ' + aiResponse);
            System.debug('AI SUCCESS: Response length - ' + aiResponse.length());
            
            // Parse AI response
            ObjectStructure result = parseAIResponse(aiResponse);
            if (result != null) {
                System.debug('AI GENERATION: Successfully generated object with ' + result.fields.size() + ' fields');
            } else {
                System.debug('AI GENERATION: Failed to parse AI response, will use fallback');
            }
            return result;
            
        } catch (aiplatform.ModelsAPI.createGenerations_ResponseException e) {
            System.debug('AI API Error: ' + e.responseCode + ' - ' + e);
            System.debug('FALLBACK: Using pattern matching due to AI API error');
            return parsePromptFallback(prompt);
        } catch (Exception e) {
            System.debug('AI Generation Error: ' + e.getMessage());
            System.debug('FALLBACK: Using pattern matching due to general error');
            return parsePromptFallback(prompt);
        }
    }
    
    @TestVisible
    private static ObjectStructure parseAIResponse(String aiResponse) {
        try {
            // Clean AI response
            String cleanResponse = aiResponse.trim();
            if (cleanResponse.startsWith('```json')) {
                cleanResponse = cleanResponse.substring(7);
            }
            if (cleanResponse.endsWith('```')) {
                cleanResponse = cleanResponse.substring(0, cleanResponse.length() - 3);
            }
            cleanResponse = cleanResponse.trim();
            
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(cleanResponse);
            
            ObjectStructure objStructure = new ObjectStructure();
            objStructure.objectName = (String) responseMap.get('objectName');
            objStructure.description = (String) responseMap.get('description');
            objStructure.fields = new List<FieldDefinition>();
            
            // Track field names to avoid duplicates
            Set<String> existingFieldNames = new Set<String>();
            
            List<Object> fieldsData = (List<Object>) responseMap.get('fields');
            if (fieldsData != null) {
                for (Object fieldObj : fieldsData) {
                    Map<String, Object> fieldMap = (Map<String, Object>) fieldObj;
                    
                    String fieldName = (String) fieldMap.get('fieldName');
                    
                    // Skip reserved field names and variations
                    Set<String> reservedFields = new Set<String>{'Name', 'Owner', 'CreatedBy', 'LastModifiedBy', 'Id', 'CreatedDate', 'LastModifiedDate'};
                    String fieldNameLower = fieldName.toLowerCase();
                    
                    // Skip if exact match or contains 'name'
                    if (reservedFields.contains(fieldName) || fieldNameLower.contains('name')) {
                        continue;
                    }
                    
                    // Skip if field already exists (case-insensitive check)
                    if (existingFieldNames.contains(fieldNameLower)) {
                        System.debug('Skipping duplicate field: ' + fieldName);
                        continue;
                    }
                    existingFieldNames.add(fieldNameLower);
                    
                    // Note: Removed common field filtering to allow all user-requested fields
                    
                    FieldDefinition field = new FieldDefinition();
                    field.fieldName = fieldName;
                    field.fieldLabel = (String) fieldMap.get('fieldLabel');
                    field.fieldType = (String) fieldMap.get('fieldType');
                    
                    Object lengthObj = fieldMap.get('length');
                    if (lengthObj != null) {
                        field.length = lengthObj instanceof Integer ? (Integer) lengthObj : Integer.valueOf(String.valueOf(lengthObj));
                    }
                    
                    // Handle picklist values
                    List<Object> picklistValues = (List<Object>) fieldMap.get('picklistValues');
                    if (picklistValues != null) {
                        field.picklistValues = new List<String>();
                        for (Object value : picklistValues) {
                            field.picklistValues.add(String.valueOf(value));
                        }
                    }
                    
                    // Handle lookup/master-detail reference
                    String referenceTo = (String) fieldMap.get('referenceTo');
                    if (referenceTo != null) {
                        field.referenceTo = referenceTo;
                    }
                    
                    objStructure.fields.add(field);
                }
            }
            
            System.debug('AI PARSE SUCCESS: Generated ' + objStructure.fields.size() + ' fields for ' + objStructure.objectName);
            return objStructure;
            
        } catch (Exception e) {
            System.debug('AI PARSE ERROR: ' + e.getMessage());
            System.debug('AI PARSE ERROR: Raw response was - ' + aiResponse);
            return null;
        }
    }
    
    @TestVisible
    private static ObjectStructure parsePromptFallback(String prompt) {
        System.debug('FALLBACK METHOD: Parsing prompt - ' + prompt);
        String lowerPrompt = prompt.toLowerCase();
        
        // Extract object name with better pattern matching
        String objectName = 'CustomObject';
        Pattern p = Pattern.compile('create\\s+(?:a\\s+)?([a-zA-Z_]+)\\s+object');
        Matcher m = p.matcher(lowerPrompt);
        if (m.find()) {
            objectName = capitalizeFirst(m.group(1));
        } else {
            // Extract any meaningful noun from the prompt
            objectName = extractObjectNameFromPrompt(lowerPrompt);
        }
        
        String description = 'Custom ' + objectName + ' object created via Agentforce';
        
        // Extract fields based on object type
        List<FieldDefinition> fields = getDefaultFields(objectName.toLowerCase());
        System.debug('FALLBACK FIELDS: Generated ' + fields.size() + ' fields for ' + objectName);
        
        ObjectStructure obj = new ObjectStructure();
        obj.objectName = objectName;
        obj.description = description;
        obj.fields = fields;
        return obj;
    }
    
    @TestVisible
    private static String getFieldType(String fieldName) {
        if (fieldName.contains('email')) return 'Email';
        if (fieldName.contains('phone')) return 'Phone';
        if (fieldName.contains('date')) return 'Date';
        if (fieldName.contains('price') || fieldName.contains('amount') || fieldName.contains('year')) return 'Number';
        if (fieldName.contains('description') || fieldName.contains('comment')) return 'LongTextArea';
        return 'Text';
    }
    
    private static List<FieldDefinition> getDefaultFields(String objectName) {
        // Generic fallback fields that work for any business object
        List<FieldDefinition> fields = new List<FieldDefinition>();
        fields.add(createField('Description', 'Description', 'LongTextArea'));
        fields.add(createField('Status', 'Status', 'Picklist'));
        fields.add(createField('Category', 'Category', 'Text'));
        fields.add(createField('Priority', 'Priority', 'Picklist'));
        return fields;
    }
    
    private static String extractObjectNameFromPrompt(String prompt) {
        // Try to extract meaningful object name from prompt
        String[] words = prompt.split('\\s+');
        for (String word : words) {
            word = word.replaceAll('[^a-zA-Z]', ''); // Remove non-letters
            if (word.length() > 3 && !isCommonWord(word)) {
                return capitalizeFirst(word);
            }
        }
        return 'CustomObject';
    }
    
    private static Boolean isCommonWord(String word) {
        Set<String> commonWords = new Set<String>{
            'create', 'object', 'with', 'have', 'need', 'want', 'system', 'handle', 'manage',
            'something', 'anything', 'everything', 'business', 'company', 'organization'
        };
        return commonWords.contains(word.toLowerCase());
    }
    
    private static FieldDefinition createField(String fieldName, String fieldLabel, String fieldType) {
        FieldDefinition field = new FieldDefinition();
        field.fieldName = fieldName;
        field.fieldLabel = fieldLabel;
        field.fieldType = fieldType;
        if (fieldType == 'Text') field.length = 255;
        if (fieldType == 'LongTextArea') field.length = 32768;
        if (fieldType == 'Lookup') field.referenceTo = 'Account';
        
        // Add generic picklist values
        if (fieldType == 'Picklist') {
            field.picklistValues = new List<String>();
            if (fieldName == 'Status') {
                field.picklistValues.addAll(new String[]{'New', 'In Progress', 'Completed', 'Cancelled'});
            } else if (fieldName == 'Priority') {
                field.picklistValues.addAll(new String[]{'Low', 'Medium', 'High', 'Critical'});
            } else {
                field.picklistValues.addAll(new String[]{'Option 1', 'Option 2', 'Option 3'});
            }
        }
        
        return field;
    }
    
    @TestVisible
    private static String generateObjectXML(String objectName, String description, List<FieldDefinition> fields) {
        String xml = '<?xml version="1.0" encoding="UTF-8"?>\n<CustomObject xmlns="http://soap.sforce.com/2006/04/metadata">\n';
        xml += '    <label>' + objectName + '</label>\n';
        xml += '    <pluralLabel>' + objectName + 's</pluralLabel>\n';
        xml += '    <description>' + description + '</description>\n';
        xml += '    <deploymentStatus>Deployed</deploymentStatus>\n';
        // Check if object has Master-Detail fields
        Boolean hasMasterDetail = false;
        for (FieldDefinition field : fields) {
            if (field.fieldType == 'MasterDetail') {
                hasMasterDetail = true;
                break;
            }
        }
        
        // Set appropriate sharing model
        String sharingModel = hasMasterDetail ? 'ControlledByParent' : 'ReadWrite';
        xml += '    <sharingModel>' + sharingModel + '</sharingModel>\n';
        xml += '    <nameField><label>' + objectName + ' Name</label><type>Text</type></nameField>\n';
        
        for (FieldDefinition field : fields) {
            xml += '    <fields>\n';
            String fieldApiName = field.fieldName.endsWith('__c') ? field.fieldName : field.fieldName + '__c';
            xml += '        <fullName>' + fieldApiName + '</fullName>\n';
            xml += '        <label>' + field.fieldLabel + '</label>\n';
            xml += '        <type>' + field.fieldType + '</type>\n';
            if (field.fieldType == 'Number') {
                xml += '        <precision>18</precision>\n        <scale>0</scale>\n';
            }
            if (field.fieldType == 'Currency') {
                xml += '        <precision>18</precision>\n        <scale>2</scale>\n';
            }
            if (field.fieldType == 'Percent') {
                xml += '        <precision>18</precision>\n        <scale>2</scale>\n';
            }
            if (field.length != null && (field.fieldType == 'Text' || field.fieldType == 'LongTextArea' || field.fieldType == 'TextArea')) {
                xml += '        <length>' + field.length + '</length>\n';
            } else if (field.fieldType == 'LongTextArea' && field.length == null) {
                xml += '        <length>32768</length>\n';
            } else if (field.fieldType == 'TextArea' && field.length == null) {
                xml += '        <length>255</length>\n';
            }
            
            if (field.fieldType == 'LongTextArea' || field.fieldType == 'TextArea') {
                xml += '        <visibleLines>3</visibleLines>\n';
            }
            if (field.fieldType == 'MultiselectPicklist') {
                xml += '        <visibleLines>4</visibleLines>\n';
            }
            
            if (field.fieldType == 'Checkbox') {
                xml += '        <defaultValue>false</defaultValue>\n';
            }
            
            if ((field.fieldType == 'Picklist' || field.fieldType == 'MultiselectPicklist') && field.picklistValues != null) {
                xml += '        <valueSet>\n';
                xml += '            <restricted>true</restricted>\n';
                xml += '            <valueSetDefinition>\n';
                xml += '                <sorted>false</sorted>\n';
                for (String picklistValue : field.picklistValues) {
                    xml += '                <value>\n';
                    xml += '                    <fullName>' + picklistValue + '</fullName>\n';
                    xml += '                    <default>false</default>\n';
                    xml += '                    <label>' + picklistValue + '</label>\n';
                    xml += '                </value>\n';
                }
                xml += '            </valueSetDefinition>\n';
                xml += '        </valueSet>\n';
            }
            
            if ((field.fieldType == 'Lookup' || field.fieldType == 'MasterDetail') && field.referenceTo != null) {
                // Ensure custom objects have __c suffix
                String referenceObject = field.referenceTo;
                Set<String> standardObjects = new Set<String>{'Account', 'Contact', 'User', 'Opportunity', 'Case', 'Lead', 'Campaign', 'Product2'};
                if (!standardObjects.contains(referenceObject) && !referenceObject.endsWith('__c')) {
                    referenceObject += '__c';
                }
                xml += '        <referenceTo>' + referenceObject + '</referenceTo>\n';
                String relationshipName = field.fieldName.replace('__c', '').replace('Id', '');
                xml += '        <relationshipName>' + relationshipName + '</relationshipName>\n';
                xml += '        <relationshipLabel>' + field.fieldLabel + '</relationshipLabel>\n';
                
                if (field.fieldType == 'MasterDetail') {
                    xml += '        <reparentableMasterDetail>false</reparentableMasterDetail>\n';
                    xml += '        <writeRequiresMasterRead>false</writeRequiresMasterRead>\n';
                }
            }
            xml += '        <required>false</required>\n    </fields>\n';
        }
        
        xml += '</CustomObject>';
        return xml;
    }
    
    private static String capitalizeFirst(String input) {
        return String.isBlank(input) ? input : input.substring(0, 1).toUpperCase() + input.substring(1).toLowerCase();
    }
    
    public class FieldDefinition {
        @AuraEnabled public String fieldName;
        @AuraEnabled public String fieldLabel;
        @AuraEnabled public String fieldType;
        @AuraEnabled public Integer length;
        @AuraEnabled public List<String> picklistValues;
        @AuraEnabled public String referenceTo;
    }
    
    public class FlowRequest {
        @InvocableVariable(label='User Message' description='Prompt for object creation' required=true)
        public String userMessage;
    }
    
    public class FlowResponse {
        @InvocableVariable(label='Response Message' description='Result of object creation')
        public String responseMessage;
    }

    
    @TestVisible
    private static String generatePreviewResponse(String prompt, String sessionId, String conversationHistory) {
        try {
            String enhancedPrompt = prompt;
            
            // If we have conversation history, include context for modifications
            if (String.isNotBlank(conversationHistory) && conversationHistory != '[]') {
                List<Object> history = (List<Object>) JSON.deserializeUntyped(conversationHistory);
                if (!history.isEmpty()) {
                    Map<String, Object> lastEntry = (Map<String, Object>) history[history.size() - 1];
                    String lastResult = (String) lastEntry.get('result');
                    
                    // Try to parse the last result as object structure
                    try {
                        Map<String, Object> currentObj = (Map<String, Object>) JSON.deserializeUntyped(lastResult);
                        enhancedPrompt = 'Current object structure: ' + lastResult + '. ' +
                                       'User modification request: "' + prompt + '". ' +
                                       'Apply the requested changes and return the updated object structure.';
                    } catch (Exception ex) {
                        // If parsing fails, use original prompt
                    }
                }
            }
            
            // Use AI to generate/modify object structure
            ObjectStructure objStructure = generateObjectWithAI(enhancedPrompt);
            if (objStructure == null) {
                return 'ERROR: AI could not process request';
            }
            
            // Return JSON for preview mode
            Map<String, Object> previewResponse = new Map<String, Object>{
                'objectName' => objStructure.objectName,
                'description' => objStructure.description,
                'fields' => objStructure.fields,
                'sessionId' => sessionId,
                'mode' => 'preview'
            };
            
            return JSON.serialize(previewResponse);
            
        } catch (Exception e) {
            return 'ERROR: ' + e.getMessage();
        }
    }
    
    @TestVisible
    private static String deployFromJson(String objectJson) {
        try {
            Map<String, Object> objData = (Map<String, Object>) JSON.deserializeUntyped(objectJson);
            String objectName = (String) objData.get('objectName');
            String description = (String) objData.get('description');
            List<Object> fieldsData = (List<Object>) objData.get('fields');
            
            List<FieldDefinition> fields = new List<FieldDefinition>();
            if (fieldsData != null) {
                for (Object fieldObj : fieldsData) {
                    Map<String, Object> fieldMap = (Map<String, Object>) fieldObj;
                    FieldDefinition field = new FieldDefinition();
                    field.fieldName = (String) fieldMap.get('fieldName');
                    field.fieldLabel = (String) fieldMap.get('fieldLabel');
                    field.fieldType = (String) fieldMap.get('fieldType');
                    field.length = (Integer) fieldMap.get('length');
                    // Handle picklist values with proper type conversion
                    Object picklistObj = fieldMap.get('picklistValues');
                    if (picklistObj != null) {
                        List<Object> picklistValues = (List<Object>) picklistObj;
                        field.picklistValues = new List<String>();
                        for (Object value : picklistValues) {
                            field.picklistValues.add(String.valueOf(value));
                        }
                    }
                    field.referenceTo = (String) fieldMap.get('referenceTo');
                    fields.add(field);
                }
            }
            
            String objectXML = generateObjectXML(objectName, description, fields);
            
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://quikitaiwahinno.quikit.ai/deploy');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(120000);
            
            Map<String, Object> payload = new Map<String, Object>{
                'xml' => objectXML,
                'type' => 'CustomObject',
                'objectApiName' => objectName + '__c',
                'sessionId' => UserInfo.getSessionId(),
                'instanceUrl' => URL.getOrgDomainUrl().toExternalForm(),
                'orgId' => UserInfo.getOrganizationId()
            };
            
            req.setBody(JSON.serialize(payload));
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() == 200) {
                Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Boolean success = (Boolean) result.get('success');
                return success ? 'SUCCESS: Object "' + objectName + '__c" deployed!' : 'ERROR: ' + result.get('error');
            }
            
            return 'ERROR: Server unavailable';
        } catch (Exception e) {
            return 'ERROR: Failed to deploy: ' + e.getMessage();
        }
    }
    
    @TestVisible
    public class ObjectStructure {
        public String objectName;
        public String description;
        public List<FieldDefinition> fields;
    }
}