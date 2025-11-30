/**
 * @description Test class for EngagementController
 * @author Acme Services Developer
 */
@isTest
private class EngagementControllerTest {
    
    /**
     * @description Setup test data
     */
    @TestSetup
    static void setupTestData() {
        // Create Account
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
        // Create Contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id
        );
        insert testContact;
        
        // Create Opportunity
        Opportunity testOpp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 50000.00,
            AccountId = testAccount.Id
        );
        insert testOpp;
        
        // Create Engagement
        Engagement__c testEngagement = new Engagement__c(
            Name = 'Test Engagement',
            Account__c = testAccount.Id,
            Primary_Contact__c = testContact.Id,
            Related_Opportunity__c = testOpp.Id,
            Status__c = 'In Progress',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30),
            Budget__c = 25000.00
        );
        insert testEngagement;
        
        // Create completed Task for Engagement
        Task completedTask = new Task(
            Subject = 'Completed Test Task',
            WhatId = testEngagement.Id,
            Status = 'Completed',
            ActivityDate = Date.today()
        );
        insert completedTask;
        
        // Create upcoming Event for Engagement
        Event upcomingEvent = new Event(
            Subject = 'Test Meeting',
            WhatId = testEngagement.Id,
            StartDateTime = DateTime.now().addDays(1),
            EndDateTime = DateTime.now().addDays(1).addHours(1)
        );
        insert upcomingEvent;
    }
    
    /**
     * @description Test getActivitySummary with valid data
     */
    @isTest
    static void testGetActivitySummarySuccess() {
        Engagement__c engagement = [SELECT Id FROM Engagement__c LIMIT 1];
        
        Test.startTest();
        EngagementController.ActivitySummary summary = EngagementController.getActivitySummary(engagement.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, summary, 'Summary should not be null');
        System.assertEquals(1, summary.completedTasksCount, 'Should have 1 completed task');
        System.assertEquals(1, summary.upcomingEventsCount, 'Should have 1 upcoming event');
        System.assertEquals(50000.00, summary.opportunityAmount, 'Opportunity amount should match');
        System.assertEquals('Test Engagement', summary.engagementName, 'Engagement name should match');
    }
    
    /**
     * @description Test getActivitySummary with Engagement without Opportunity
     */
    @isTest
    static void testGetActivitySummaryNoOpportunity() {
        // Create Engagement without Opportunity
        Engagement__c engagementNoOpp = new Engagement__c(
            Name = 'Engagement No Opp',
            Status__c = 'Planned'
        );
        insert engagementNoOpp;
        
        Test.startTest();
        EngagementController.ActivitySummary summary = EngagementController.getActivitySummary(engagementNoOpp.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, summary, 'Summary should not be null');
        System.assertEquals(null, summary.opportunityAmount, 'Opportunity amount should be null');
        System.assertEquals(0, summary.completedTasksCount, 'Should have 0 completed tasks');
        System.assertEquals(0, summary.upcomingEventsCount, 'Should have 0 upcoming events');
    }
    
    /**
     * @description Test getActivitySummary with invalid Id
     */
    @isTest
    static void testGetActivitySummaryInvalidId() {
        // Use a fake Id that doesn't exist
        Id fakeId = Engagement__c.sObjectType.getDescribe().getKeyPrefix() + '000000000001';
        
        Test.startTest();
        try {
            EngagementController.ActivitySummary summary = EngagementController.getActivitySummary(fakeId);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Engagement record not found'), 'Should indicate record not found');
        }
        Test.stopTest();
    }
    
    /**
     * @description Test createFollowUpTask success
     */
    @isTest
    static void testCreateFollowUpTaskSuccess() {
        Engagement__c engagement = [SELECT Id, Name FROM Engagement__c LIMIT 1];
        
        Test.startTest();
        Id taskId = EngagementController.createFollowUpTask(engagement.Id, engagement.Name);
        Test.stopTest();
        
        System.assertNotEquals(null, taskId, 'Task Id should not be null');
        
        Task createdTask = [SELECT Id, Subject, WhatId, Type, ActivityDate, Status FROM Task WHERE Id = :taskId];
        System.assertEquals('Follow-up on ' + engagement.Name, createdTask.Subject, 'Subject should match');
        System.assertEquals(engagement.Id, createdTask.WhatId, 'WhatId should be the Engagement Id');
        System.assertEquals('Call', createdTask.Type, 'Type should be Call');
        System.assertEquals(Date.today().addDays(1), createdTask.ActivityDate, 'Due date should be tomorrow');
        System.assertEquals('Not Started', createdTask.Status, 'Status should be Not Started');
    }
    
    /**
     * @description Test createFollowUpTask with null recordId
     */
    @isTest
    static void testCreateFollowUpTaskNullId() {
        Test.startTest();
        try {
            EngagementController.createFollowUpTask(null, 'Test Engagement');
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Engagement record Id is required'), 'Should indicate Id is required');
        }
        Test.stopTest();
    }
    
    /**
     * @description Test ActivitySummary wrapper class initialization
     */
    @isTest
    static void testActivitySummaryWrapper() {
        EngagementController.ActivitySummary summary = new EngagementController.ActivitySummary();
        
        System.assertEquals(0, summary.completedTasksCount, 'Initial completed tasks count should be 0');
        System.assertEquals(0, summary.upcomingEventsCount, 'Initial upcoming events count should be 0');
        System.assertEquals(null, summary.opportunityAmount, 'Initial opportunity amount should be null');
        System.assertEquals('', summary.engagementName, 'Initial engagement name should be empty');
    }
}
