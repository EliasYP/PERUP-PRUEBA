import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getActivitySummary from '@salesforce/apex/EngagementController.getActivitySummary';
import createFollowUpTask from '@salesforce/apex/EngagementController.createFollowUpTask';

/**
 * @description LWC component that displays a summary of engagement activities
 * and provides a quick follow-up call button
 */
export default class EngagementSummary extends LightningElement {
    @api recordId;
    
    @track opportunityAmount = null;
    @track completedTasksCount = 0;
    @track upcomingEventsCount = 0;
    @track engagementName = '';
    @track error = false;
    @track errorMessage = '';
    @track isLoading = true;
    @track isCreatingTask = false;
    @track showSuccessMessage = false;
    
    // Store the wired result for refresh capability
    wiredActivityResult;
    
    /**
     * @description Wire adapter to get activity summary from Apex
     */
    @wire(getActivitySummary, { recordId: '$recordId' })
    wiredActivitySummary(result) {
        this.wiredActivityResult = result;
        const { data, error } = result;
        
        if (data) {
            this.opportunityAmount = data.opportunityAmount;
            this.completedTasksCount = data.completedTasksCount;
            this.upcomingEventsCount = data.upcomingEventsCount;
            this.engagementName = data.engagementName;
            this.error = false;
            this.errorMessage = '';
            this.isLoading = false;
        } else if (error) {
            this.error = true;
            this.errorMessage = this.reduceErrors(error);
            this.isLoading = false;
            console.error('Error loading activity summary:', error);
        }
    }
    
    /**
     * @description Computed property to check if opportunity amount exists
     */
    get hasOpportunityAmount() {
        return this.opportunityAmount !== null && this.opportunityAmount !== undefined;
    }
    
    /**
     * @description Handle click on Quick Follow-Up Call button
     */
    async handleCreateFollowUp() {
        this.isCreatingTask = true;
        this.showSuccessMessage = false;
        
        try {
            const taskId = await createFollowUpTask({ 
                recordId: this.recordId, 
                engagementName: this.engagementName 
            });
            
            if (taskId) {
                // Show success toast
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Follow-up call task created for tomorrow!',
                        variant: 'success'
                    })
                );
                
                this.showSuccessMessage = true;
                
                // Refresh the activity data
                await refreshApex(this.wiredActivityResult);
                
                // Hide success message after 3 seconds
                // eslint-disable-next-line @lwc/lwc/no-async-operation
                setTimeout(() => {
                    this.showSuccessMessage = false;
                }, 3000);
            }
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error Creating Task',
                    message: this.reduceErrors(error),
                    variant: 'error'
                })
            );
            console.error('Error creating follow-up task:', error);
        } finally {
            this.isCreatingTask = false;
        }
    }
    
    /**
     * @description Utility method to extract error messages
     * @param {Error} errors - The error object from wire or imperative call
     * @returns {String} - Formatted error message
     */
    reduceErrors(errors) {
        if (!Array.isArray(errors)) {
            errors = [errors];
        }

        return errors
            .filter(error => !!error)
            .map(error => {
                if (Array.isArray(error.body)) {
                    return error.body.map(e => e.message).join(', ');
                } else if (error.body && typeof error.body.message === 'string') {
                    return error.body.message;
                } else if (typeof error.message === 'string') {
                    return error.message;
                }
                return error.statusText || 'Unknown error';
            })
            .join(', ');
    }
}
