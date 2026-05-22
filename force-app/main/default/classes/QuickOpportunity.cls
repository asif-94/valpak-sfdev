public class QuickOpportunity {

    public Flow.Interview.NSQuick_Opportinuty_Create myQOpptFlow { get; set; } 



    public QuickOpportunity(ApexPages.StandardController controller) {
    }

 //********************************************************************************//
    public String getNewOpptID() { 
        if (myQOpptFlow == null) return ''; 
        else return String.valueof(myQOpptFlow.vNsOpptId); 
    } 
     
    public PageReference getMyOpptPage(){ 
        PageReference p;
        system.debug('Flow:' + myQOpptFlow );
        if (myQOpptFlow == null) 
           p = new PageReference('/001'); 
        else if ( util.isblank(getNewOpptID() ))
           p = new PageReference('/001'); 
        else
            p = new PageReference('/' + getNewOpptID() );
        
        system.debug('Ret Page' + p);      
        p.setRedirect(true); 
        return p; 
        } 









































}        // Quick Oppt Extention Class