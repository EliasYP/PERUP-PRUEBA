/**
 * @description Controller for the Engagement Summary LWC component
 * Provides methods to query activity counts and create follow-up tasks
 * @author Acme Services Developer
 */
public with sharing class EngagementController {
    
    /**
     * @description Wrapper class to hold activity summary data
     */
    public class ActivitySummary {
        @AuraEnabled public Integer completedTasksCount { get; set; }
        @AuraEnabled public Integer upcomingEventsCount { get; set; }
        @AuraEnabled public Decimal opportunityAmount { get; set; }
        @AuraEnabled public String engagementName { get; set; }
        
        public ActivitySummary() {
            this.completedTasksCount = 0;
            this.upcomingEventsCount = 0;
            this.opportunityAmount = null;
            this.engagementName = '';
        }
    }
    
    /**
     * @description Gets activity summary for a given Engagement record
     * @param recordId The Id of the Engagement record
     * @return ActivitySummary object containing counts and opportunity amount
     */
    @AuraEnabled(cacheable=true)
    public static ActivitySummary getActivitySummary(Id recordId) {
        ActivitySummary summary = new ActivitySummary();
        
        try {
            // Query the Engagement record with related Opportunity
            List<Engagement__c> engagements = [
                SELECT Id, Name, Related_Opportunity__c, Related_Opportunity__r.Amount
                FROM Engagement__c
                WHERE Id = :recordId
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];
            
            if (engagements.isEmpty()) {
                throw new AuraHandledException('Engagement record not found.');
            }
            
            Engagement__c engagement = engagements[0];
            summary.engagementName = engagement.Name;
            
            // Get Related Opportunity Amount if exists
            if (engagement.Related_Opportunity__c != null && engagement.Related_Opportunity__r.Amount != null) {
                summary.opportunityAmount = engagement.Related_Opportunity__r.Amount;
            }
            
            // Count completed Tasks for this Engagement
            // Tasks are linked via WhatId
            List<AggregateResult> completedTasks = [
                SELECT COUNT(Id) taskCount
                FROM Task
                WHERE WhatId = :recordId
                AND Status = 'Completed'
                WITH SECURITY_ENFORCED
            ];
            
            if (!completedTasks.isEmpty()) {
                summary.completedTasksCount = (Integer) completedTasks[0].get('taskCount');
            }
            
            // Count upcoming Events for this Engagement
            // Events are linked via WhatId and we want future events
            List<AggregateResult> upcomingEvents = [
                SELECT COUNT(Id) eventCount
                FROM Event
                WHERE WhatId = :recordId
                AND StartDateTime >= TODAY
                WITH SECURITY_ENFORCED
            ];
            
            if (!upcomingEvents.isEmpty()) {
                summary.upcomingEventsCount = (Integer) upcomingEvents[0].get('eventCount');
            }
            
        } catch (QueryException e) {
            throw new AuraHandledException('Error querying activity data: ' + e.getMessage());
        }
        
        return summary;
    }
    
    /**
     * @description Creates a follow-up call Task for the given Engagement
     * @param recordId The Id of the Engagement record
     * @param engagementName The name of the Engagement for the subject line
     * @return The Id of the newly created Task
     */
    @AuraEnabled
    public static Id createFollowUpTask(Id recordId, String engagementName) {
        try {
            // Validate input
            if (recordId == null) {
                throw new AuraHandledException('Engagement record Id is required.');
            }
            
            // Calculate tomorrow's date
            Date dueDate = Date.today().addDays(1);
            
            // Create the follow-up Task
            Task followUpTask = new Task(
                Subject = 'Follow-up on ' + engagementName,
                WhatId = recordId,
                Type = 'Call',
                ActivityDate = dueDate,
                Status = 'Not Started',
                Priority = 'Normal',
                OwnerId = UserInfo.getUserId(),
                Description = 'Follow-up call for Engagement: ' + engagementName
            );
            
            // Check if user has create permission on Task
            if (!Schema.sObjectType.Task.isCreateable()) {
                throw new AuraHandledException('Insufficient permissions to create Tasks.');
            }
            
            insert followUpTask;
            
            return followUpTask.Id;
            
        } catch (DmlException e) {
            throw new AuraHandledException('Error creating follow-up task: ' + e.getMessage());
        }
    }
}
