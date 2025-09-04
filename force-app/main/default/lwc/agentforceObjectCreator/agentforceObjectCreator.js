import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createObjectFromPrompt from '@salesforce/apex/AgentforceExtension.createObjectFromPrompt';
import createObjectWithSession from '@salesforce/apex/AgentforceExtension.createObjectWithSession';

export default class AgentforceObjectCreator extends LightningElement {
    @track prompt = '';
    @track isLoading = false;

    @track result = '';
    @track showResult = false;
    
    // Session management for conversational flow
    @track sessionId = null;
    @track currentObjectStructure = null;
    @track showPreview = false;
    @track conversationHistory = [];
    @track isConversationMode = false;


    
    get hasPreview() {
        return this.currentObjectStructure && this.showPreview;
    }
    
    get previewFields() {
        if (!this.currentObjectStructure || !this.currentObjectStructure.fields) return [];
        return this.currentObjectStructure.fields.map(field => ({
            ...field,
            displayType: this.getDisplayType(field.fieldType)
        }));
    }
    
    get promptLabel() {
        return this.isConversationMode ? 'What would you like to change?' : 'Describe your object';
    }
    
    get promptPlaceholder() {
        return this.isConversationMode ? 'e.g., Delete Address field, Add Status picklist, Change Email to Text' : 'e.g., Create a Product object with Price, Category, and Description';
    }
    
    get cardTitle() {
        return this.isConversationMode ? 'Modify Object' : 'Create Object';
    }
    
    get buttonLabel() {
        return this.isConversationMode ? 'Update Preview' : 'Create Preview';
    }
    
    getDisplayType(fieldType) {
        const typeMap = {
            'Text': '📝 Text',
            'Number': '🔢 Number', 
            'Email': '📧 Email',
            'Phone': '📞 Phone',
            'Date': '📅 Date',
            'DateTime': '🕐 Date/Time',
            'Checkbox': '☑️ Checkbox',
            'LongTextArea': '📄 Long Text',
            'Picklist': '📋 Picklist',
            'Lookup': '🔗 Lookup',
            'MasterDetail': '🔗 Master-Detail'
        };
        return typeMap[fieldType] || '📝 ' + fieldType;
    }

    handlePromptChange(event) {
        this.prompt = event.target.value;
    }

    handleAuthorizeOrg(event) {
        event.preventDefault();
        event.stopPropagation();
        
        // Open authorization URL in new window
        const authUrl = 'https://quikitaiwahinno.quikit.ai/auth/login';
        window.open(authUrl, '_blank', 'width=600,height=700');
        
        this.showToast('Info', 'Authorization window opened. Please complete the OAuth flow.', 'info');
    }





    handleCreateObject(event) {
        event.preventDefault();
        event.stopPropagation();
        
        if (!this.prompt) {
            this.showToast('Error', 'Please enter a prompt', 'error');
            return;
        }

        this.isLoading = true;
        
        // Check if this is a modification request
        const isModification = this.isModificationRequest(this.prompt);
        
        if (isModification && this.currentObjectStructure) {
            this.handleModification();
        } else {
            this.handleNewObject();
        }
    }
    
    isModificationRequest(prompt) {
        const modificationKeywords = ['change', 'modify', 'update', 'add', 'remove', 'delete', 'rename'];
        return modificationKeywords.some(keyword => prompt.toLowerCase().includes(keyword));
    }
    
    handleNewObject() {
        // Generate new session ID
        this.sessionId = this.generateSessionId();
        this.conversationHistory = [];
        
        this.callApexWithSession()
            .then(result => {
                this.processObjectResult(result);
                this.addToHistory('create', this.prompt, result);
            })
            .catch(error => {
                this.showToast('Error', 'Failed to create object: ' + error.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
    
    handleModification() {
        const modificationPrompt = `Current object: ${JSON.stringify(this.currentObjectStructure)}. User request: ${this.prompt}`;
        
        this.callApexWithSession(modificationPrompt)
            .then(result => {
                this.processObjectResult(result);
                this.addToHistory('modify', this.prompt, result);
            })
            .catch(error => {
                this.showToast('Error', 'Failed to modify object: ' + error.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
    
    callApexWithSession(customPrompt = null) {
        const promptToUse = customPrompt || this.prompt;
        
        // Ensure we have a session ID for preview mode
        if (!this.sessionId) {
            this.sessionId = this.generateSessionId();
        }
        
        console.log('Calling Apex with session:', this.sessionId);
        
        // Call the session-aware method
        return createObjectWithSession({ 
            prompt: promptToUse,
            sessionId: this.sessionId,
            conversationHistory: JSON.stringify(this.conversationHistory || [])
        });
    }
    
    processObjectResult(result) {
        try {
            // Try to parse as JSON first (preview mode)
            const parsed = JSON.parse(result);
            if (parsed.objectName && parsed.fields) {
                this.currentObjectStructure = parsed;
                this.showPreview = true;
                this.isConversationMode = true;
                this.showResult = false;
                this.showToast('Success', 'Object preview generated! Review and modify or deploy.', 'success');
                return;
            }
        } catch (e) {
            // Not JSON, handle as before
        }
        
        // Handle as deployment result
        this.handleManualDeployment(result);
    }
    
    addToHistory(action, prompt, result) {
        this.conversationHistory.push({
            timestamp: new Date().toISOString(),
            action: action,
            prompt: prompt,
            result: result
        });
    }
    
    generateSessionId() {
        return 'session_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
    }

    handleDeploy(event) {
        event.preventDefault();
        event.stopPropagation();
        
        if (!this.currentObjectStructure) {
            this.showToast('Error', 'No object to deploy', 'error');
            return;
        }
        
        this.isLoading = true;
        
        // Convert object structure to deployment
        const deployPrompt = `DEPLOY: ${JSON.stringify(this.currentObjectStructure)}`;
        
        // Use single parameter version for deployment
        createObjectFromPrompt({ prompt: deployPrompt })
            .then(result => {
                this.handleManualDeployment(result);
                this.addToHistory('deploy', 'Deploy object', result);
            })
            .catch(error => {
                this.showToast('Error', 'Deployment failed: ' + error.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
    
    handleStartOver(event) {
        event.preventDefault();
        event.stopPropagation();
        
        this.sessionId = null;
        this.currentObjectStructure = null;
        this.showPreview = false;
        this.conversationHistory = [];
        this.isConversationMode = false;
        this.showResult = false;
        this.prompt = '';
        
        this.showToast('Info', 'Started new conversation', 'info');
    }

    handleManualDeployment(result) {
        if (result.startsWith('ERROR:')) {
            this.showToast('Error', result, 'error');
        } else {
            this.result = result;
            this.showResult = true;
            this.showPreview = false;
            this.showToast('Success', 'XML generated! Copy and deploy via Workbench or VS Code.', 'success');
        }
    }



    handleCopyXML(event) {
        event.preventDefault();
        event.stopPropagation();
        
        navigator.clipboard.writeText(this.result).then(() => {
            this.showToast('Success', 'XML copied to clipboard!', 'success');
        }).catch(() => {
            // Fallback for older browsers
            const textArea = document.createElement('textarea');
            textArea.value = this.result;
            document.body.appendChild(textArea);
            textArea.select();
            document.execCommand('copy');
            document.body.removeChild(textArea);
            this.showToast('Success', 'XML copied to clipboard!', 'success');
        });
    }



    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}