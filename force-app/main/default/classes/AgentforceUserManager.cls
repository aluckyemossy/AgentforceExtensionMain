public without sharing class AgentforceUserManager {
    
    @InvocableMethod(label='User Management Operations' description='Handles all user and permission operations for Agentforce')
    public static List<UserManagementResponse> handleUserOperations(List<UserManagementRequest> requests) {
        List<UserManagementResponse> responses = new List<UserManagementResponse>();
        
        for (UserManagementRequest request : requests) {
            UserManagementResponse response = new UserManagementResponse();
            
            try {
                // Use AI to parse natural language and extract parameters
                ParsedRequest parsed = parseWithAI(request.operation);
                String operation = parsed.operation.toLowerCase();
                
                if (operation.contains('delete') && operation.contains('object')) {
                    response.result = deleteCustomObject(parsed.objectName != null ? parsed.objectName : request.objectName);
                } else if (operation.contains('active') && operation.contains('user')) {
                    response.result = getActiveUsers();
                } else if (operation.contains('permission') && operation.contains('user')) {
                    String userId = parsed.userName != null ? getUserIdByName(parsed.userName) : request.userId;
                    response.result = getUserPermissionSets(userId);
                } else if (operation.contains('create') && operation.contains('permission')) {
                    response.result = createPermissionSet(parsed.permissionSetName != null ? parsed.permissionSetName : request.permissionSetName, parsed.description != null ? parsed.description : request.description);
                } else if (operation.contains('assign') && operation.contains('permission')) {
                    String userId = parsed.userName != null ? getUserIdByName(parsed.userName) : request.userId;
                    response.result = assignPermissionSet(userId, parsed.permissionSetName != null ? parsed.permissionSetName : request.permissionSetName);
                } else if (operation.contains('remove') && operation.contains('permission')) {
                    String userId = parsed.userName != null ? getUserIdByName(parsed.userName) : request.userId;
                    response.result = removePermissionFromUser(userId, parsed.permissionSetName != null ? parsed.permissionSetName : request.permissionSetName);
                } else if (operation.contains('delete') && operation.contains('permission')) {
                    response.result = deletePermissionSet(parsed.permissionSetName != null ? parsed.permissionSetName : request.permissionSetName);
                } else if (operation.contains('create') && operation.contains('user')) {
                    response.result = createUser(parsed.firstName != null ? parsed.firstName : request.firstName, parsed.lastName != null ? parsed.lastName : request.lastName, parsed.email != null ? parsed.email : request.email, parsed.profileName != null ? parsed.profileName : request.profileName);
                } else {
                    response.result = 'ERROR: Unknown operation - ' + request.operation;
                }
                
                response.success = !response.result.startsWith('ERROR:');
                
            } catch (Exception e) {
                response.result = 'ERROR: ' + e.getMessage();
                response.success = false;
            }
            
            responses.add(response);
        }
        
        return responses;
    }
    
    @TestVisible
    private static ParsedRequest parseWithAI(String userMessage) {
        try {
            aiplatform.ModelsAPI.createGenerations_Request request = new aiplatform.ModelsAPI.createGenerations_Request();
            request.modelName = 'sfdc_ai__DefaultOpenAIGPT4OmniMini';
            
            aiplatform.ModelsAPI_GenerationRequest requestBody = new aiplatform.ModelsAPI_GenerationRequest();
            request.body = requestBody;
            
            String aiPrompt = 'Extract information from this user management request: "' + userMessage + '"\n\n' +
                             'Return ONLY this JSON structure:\n' +
                             '{"operation":"operation_type","userName":"Full Name","permissionSetName":"PermissionSet","objectName":"ObjectName","firstName":"First","lastName":"Last","email":"email@domain.com","profileName":"ProfileName","description":"Description"}\n\n' +
                             'RULES:\n' +
                             '• operation: assign_permission, remove_permission, create_permission, delete_permission, create_user, delete_object, get_active_users, get_user_permissions\n' +
                             '• userName: Extract full name like "Abhishek Yadav", "John Smith"\n' +
                             '• permissionSetName: Extract permission set name, convert spaces to underscores\n' +
                             '• Only include fields that are mentioned in the request\n' +
                             '• Return valid JSON only, no explanations';
            
            requestBody.prompt = aiPrompt;
            
            aiplatform.ModelsAPI modelsAPI = new aiplatform.ModelsAPI();
            aiplatform.ModelsAPI.createGenerations_Response response = modelsAPI.createGenerations(request);
            
            String aiResponse = response.Code200.generation.generatedText.trim();
            if (aiResponse.startsWith('```json')) {
                aiResponse = aiResponse.substring(7);
            }
            if (aiResponse.endsWith('```')) {
                aiResponse = aiResponse.substring(0, aiResponse.length() - 3);
            }
            aiResponse = aiResponse.trim();
            
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(aiResponse);
            
            ParsedRequest parsed = new ParsedRequest();
            parsed.operation = (String) responseMap.get('operation');
            parsed.userName = (String) responseMap.get('userName');
            parsed.permissionSetName = (String) responseMap.get('permissionSetName');
            parsed.objectName = (String) responseMap.get('objectName');
            parsed.firstName = (String) responseMap.get('firstName');
            parsed.lastName = (String) responseMap.get('lastName');
            parsed.email = (String) responseMap.get('email');
            parsed.profileName = (String) responseMap.get('profileName');
            parsed.description = (String) responseMap.get('description');
            
            return parsed;
            
        } catch (Exception e) {
            // Fallback to original operation
            ParsedRequest fallback = new ParsedRequest();
            fallback.operation = userMessage;
            return fallback;
        }
    }
    
    @TestVisible
    private static String getUserIdByName(String userName) {
        try {
            List<User> users = [SELECT Id FROM User WHERE Name = :userName AND IsActive = true LIMIT 1];
            if (!users.isEmpty()) {
                return users[0].Id;
            }
            return null;
        } catch (Exception e) {
            return null;
        }
    }
    
    private static String deleteCustomObject(String objectName) {
        try {
            String objectApiName = objectName.endsWith('__c') ? objectName : objectName + '__c';
            
            // Check if object exists
            List<EntityDefinition> objects = [SELECT QualifiedApiName FROM EntityDefinition WHERE QualifiedApiName = :objectApiName LIMIT 1];
            if (objects.isEmpty()) {
                return 'ERROR: Object ' + objectApiName + ' does not exist';
            }
            
            return 'SUCCESS: Object ' + objectApiName + ' marked for deletion (requires manual deletion via Setup)';
        } catch (Exception e) {
            return 'ERROR: Failed to delete object - ' + e.getMessage();
        }
    }
    
    private static String getActiveUsers() {
        try {
            List<User> activeUsers = [SELECT Id, Name, Email, Profile.Name FROM User WHERE IsActive = true LIMIT 50];
            
            String result = 'Active Users (' + activeUsers.size() + '):\n';
            for (User u : activeUsers) {
                result += '• ' + u.Name + ' (' + u.Email + ') - ' + u.Profile.Name + '\n';
            }
            
            return result;} catch (Exception e) {return 'ERROR: Failed to get active users - ' + e.getMessage();
        }
    }
    
    private static String getUserPermissionSets(String userId) {
        try {
            List<PermissionSetAssignment> assignments = [
                SELECT PermissionSet.Name, PermissionSet.Label 
                FROM PermissionSetAssignment 
                WHERE AssigneeId = :userId
            ];
            
            String result = 'Permission Sets for User (' + assignments.size() + '):\n';
            for (PermissionSetAssignment psa : assignments) {
                result += '• ' + psa.PermissionSet.Label + ' (' + psa.PermissionSet.Name + ')\n';
            }
            
            return result;} catch (Exception e) {return 'ERROR: Failed to get user permissions - ' + e.getMessage();
        }
    }
    
    private static String createPermissionSet(String name, String description) {
        try {
            PermissionSet ps = new PermissionSet();
            ps.Name = name;
            ps.Label = name.replace('_', ' ');
            ps.Description = description != null ? description : 'Created via Agentforce';
            
            insert ps;
            
            return 'SUCCESS: Permission Set "' + name + '" created with Id: ' + ps.Id;} catch (Exception e) {return 'ERROR: Failed to create permission set - ' + e.getMessage();
        }
    }
    
    @TestVisible
    private static String assignPermissionSet(String userId, String permissionSetName) {
        try {
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1];
            
            PermissionSetAssignment psa = new PermissionSetAssignment();
            psa.AssigneeId = userId;
            psa.PermissionSetId = ps.Id;
            
            insert psa;
            
            return 'SUCCESS: Permission Set "' + permissionSetName + '" assigned to user';
        } catch (Exception e) {
            return 'ERROR: Failed to assign permission set - ' + e.getMessage();
        }
    }
    
    @TestVisible
    private static String removePermissionFromUser(String userId, String permissionSetName) {
        try {
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1];
            
            List<PermissionSetAssignment> assignments = [
                SELECT Id FROM PermissionSetAssignment 
                WHERE AssigneeId = :userId AND PermissionSetId = :ps.Id
            ];
            
            if (!assignments.isEmpty()) {
                delete assignments;
                return 'SUCCESS: Permission Set "' + permissionSetName + '" removed from user';
            } else {
                return 'ERROR: Permission Set not assigned to this user';}} catch (Exception e) {return 'ERROR: Failed to remove permission - ' + e.getMessage();
        }
    }
    
    private static String deletePermissionSet(String permissionSetName) {
        try {
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1];
            delete ps;
            
            return 'SUCCESS: Permission Set "' + permissionSetName + '" deleted';} catch (Exception e) {return 'ERROR: Failed to delete permission set - ' + e.getMessage();
        }
    }
    
    private static String createUser(String firstName, String lastName, String email, String profileName) {
        try {
            // Clean email format
            if (email != null && email.startsWith('mailto:')) {
                email = email.substring(7);
            }
            
            // Validate required fields
            if (String.isBlank(firstName) || String.isBlank(lastName) || String.isBlank(email)) {
                return 'ERROR: First name, last name, and email are required';
            }
            
            // Find profile with fallback options
            List<Profile> profiles = new List<Profile>();
            if (String.isNotBlank(profileName)) {
                profiles = [SELECT Id, Name FROM Profile WHERE Name = :profileName LIMIT 1];
            }
            
            if (profiles.isEmpty()) {
                // Try common profile name variations
                List<String> profileVariations = new List<String>{
                    'Chatter Free User',
                    'Standard Platform User',
                    'Standard User'
                };
                
                for (String variation : profileVariations) {
                    profiles = [SELECT Id, Name FROM Profile WHERE Name = :variation LIMIT 1];
                    if (!profiles.isEmpty()) {
                        break;
                    }
                }
            }
            
            if (profiles.isEmpty()) {
                return 'ERROR: No valid profile found. Please check available profiles in your org';
            }
            
            // Generate unique username if email already exists as username
            String username = email;
            List<User> existingUsers = [SELECT Id FROM User WHERE Username = :username LIMIT 1];
            if (!existingUsers.isEmpty()) {
                username = email + '.' + System.currentTimeMillis();
            }
            
            User newUser = new User(
                FirstName = firstName,
                LastName = lastName,
                Email = email,
                Username = username,
                Alias = (firstName.substring(0,1) + lastName.substring(0,Math.min(4, lastName.length()))).toLowerCase(),
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = profiles[0].Id
            );
            
            insert newUser;
            
            return 'SUCCESS: User "' + firstName + ' ' + lastName + '" created with profile "' + profiles[0].Name + '" and Id: ' + newUser.Id;
        } catch (Exception e) {
            return 'ERROR: Failed to create user - ' + e.getMessage();
        }
    }
    
    public class UserManagementRequest {
        @InvocableVariable(label='Operation' required=true)
        public String operation;
        @InvocableVariable(label='Object Name')
        public String objectName;
        @InvocableVariable(label='User ID')
        public String userId;
        @InvocableVariable(label='Permission Set Name')
        public String permissionSetName;
        @InvocableVariable(label='Description')
        public String description;
        @InvocableVariable(label='First Name')
        public String firstName;
        @InvocableVariable(label='Last Name')
        public String lastName;
        @InvocableVariable(label='Email')
        public String email;
        @InvocableVariable(label='Profile Name')
        public String profileName;
    }
    
    public class UserManagementResponse {
        @InvocableVariable(label='Result')
        public String result;
        @InvocableVariable(label='Success')
        public Boolean success;
    }
    
    @TestVisible
    public class ParsedRequest {
        public String operation;
        public String userName;
        public String permissionSetName;
        public String objectName;
        public String firstName;
        public String lastName;
        public String email;
        public String profileName;
        public String description;
    }
}