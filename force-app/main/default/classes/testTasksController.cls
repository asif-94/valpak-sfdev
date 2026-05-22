/* May 2015: This My Tasks lightning component is created for Salesforce Lab competition by Kashi Ahmed http://www.kashifahmed.com */
/* July 2016: Updated after Summer 16 rel to fix bugs -  Kashi Ahmed http://www.kashifahmed.com */

@isTest(SeeAllData=true)

public class testTasksController {

     static testMethod void runPositiveTestCases() {
         
         String fltr = 'All Open'; 

         // Create an Task record to test your Trigger and relate it with the Quote created
         Task t = new Task(Subject='Test Task 01',Priority='Normal',Status='Not Started', ActivityDate = Date.today().addDays(7));
         
         // Start the Unit Test
         test.startTest();
         
         insert t;
         // Call Aura MyTask method to get all tasks and test with filter
         tasksController.MyTask();
         tasksController.TaskByFilter(fltr);

         // change the filter value and call TaskByFilters
         fltr = 'ThisMonth';
         tasksController.TaskByFilter(fltr);
         
         // change the filter value and call TaskByFilters
         fltr = 'Overdue';
         tasksController.TaskByFilter(fltr);
         
         // change the filter value and call TaskByFilters
         fltr = 'Today';
         tasksController.TaskByFilter(fltr);
         
         // change the filter value and call TaskByFilters
         fltr = 'TodayOverdue';
         tasksController.TaskByFilter(fltr);
         
         // change the filter value and call TaskByFilters
         fltr = 'Tomorrow';
         tasksController.TaskByFilter(fltr);
         
         // change the filter value and call TaskByFilters
         fltr = 'NextSevenDays';
         tasksController.TaskByFilter(fltr);
         
        // change the filter value to invalid to call else part
         fltr = 'Invalid';
         tasksController.TaskByFilter(fltr);

         // Stop the Unit Test
         test.stopTest();
         
         System.assertEquals('Test Task 01', t.subject);

         
     } // end runPositiveTestCases
} // end class