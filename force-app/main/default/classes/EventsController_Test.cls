@isTest
private class EventsController_Test {

    @isTest
    static void myUnitTest() {
        Event ev = new Event();
        ev.subject = 'Test';
        ev.StartDateTime = system.now();
        ev.DurationInMinutes = 10;
        insert ev;

        Test.startTest();
        List<Event> lstevents = EventsController.MyEvent();

        List<Event> lstfil1 = EventsController.EventByFilter('AllFuture');
        List<Event> lstfil2 = EventsController.EventByFilter('ThisMonth');
        List<Event> lstfil3 = EventsController.EventByFilter('Today');
        List<Event> lstfil4 = EventsController.EventByFilter('Tomorrow');
        List<Event> lstfil5 = EventsController.EventByFilter('LastSevenDays');
        List<Event> lstfil6 = EventsController.EventByFilter('NextSevenDays');
        List<Event> lstfil7 = EventsController.EventByFilter('Test');


        Test.stopTest();
    }
}