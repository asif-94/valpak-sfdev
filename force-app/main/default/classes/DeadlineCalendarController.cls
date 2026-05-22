public with sharing class DeadlineCalendarController {
    @AuraEnabled(cacheable=true)
    public static List<Deadline> getDeadlines(Date startDate, Date endDate , Boolean paramBlue, Boolean paramClipp, Boolean paramSolo) {
        List<Deadline> deadlines = new List<Deadline>();
        // Mail Dates
        for(ZVP_Job__c j:[select Id,Name, ZVP_MailDate__c, ZVP_is_Clipper_Magazine__c, 
                    ZVP_Job_Franchise_Display_Name__c 
                    from ZVP_Job__c where ZVP_MailDate__c >= :startDate
                    and ZVP_MailDate__c <= :endDate
                    ORDER BY ZVP_MailDate__c ASC, ZVP_Job_Franchise_Display_Name__c  ]){
                        if ( !paramBlue && !j.ZVP_is_Clipper_Magazine__c){
                            continue;   // Skip Blue
                        }
                        if ( !paramClipp && j.ZVP_is_Clipper_Magazine__c){
                            continue;   // Skip Clipp
                        }
                       deadline dnl = New Deadline();
                        dnl.Id = j.Id;
                        dnl.Deadline_DateTime = datetime.newInstance(j.ZVP_MailDate__c.year(), j.ZVP_MailDate__c.month(), j.ZVP_MailDate__c.day(), 00, 00, 00);
                       
                        dnl.Name = 'BMD';
                        dnl.prodType = 'Blue Env';
                        if (j.ZVP_is_Clipper_Magazine__c){
                            dnl.Name = 'CMD' ;
                            dnl.prodType = 'Clipp';
                        }
                        dnl.Name += ' - ' + j.ZVP_Job_Franchise_Display_Name__c.left(28);
                        dnl.Type = 'Mail Date';
                        dnl.Description = 'Job: ' + j.Name + ' Mail Date: ' + j.zvp_maildate__c.format() + '  Market: ' +
                            j.ZVP_Job_Franchise_Display_Name__c ;

                        dnl.Priority = 'Low';
                        deadlines.add(dnl);
                    }

    // Solo Scheduels
    if ( paramSolo){ 
     for(Event e:[SELECT Id ,StartDateTime,Subject, EndDate,  Owner.Name  FROM Event 
                        where ZVP_Owner_Name__c like 'ZVP_C%Schedule%'
                        and StartDateTime  >= :startDate
                        and StartDateTime <= :endDate
                        ORDER BY StartDateTime ASC ]){
                       deadline dnl = New Deadline();
                        dnl.Id = e.Id;
                        dnl.Deadline_DateTime =   e.StartDateTime.addHours(5);
                        
                        dnl.Name = 'SMD';
                        if (e.Owner.Name  == 'ZVP_C2-Solo Life Event Schedule'){
                            dnl.Name += ' - Solo Life Event' ;
                        } else {
                            dnl.Name += ' - Solo' ;
                        }
                        dnl.Description = 'Event: ' + e.Subject ;
                        dnl.Type = 'Mail Date';
                        dnl.Priority = 'Low';
                        dnl.prodType = 'Solo';
                        deadlines.add(dnl);
                    }
    }   // Solo

// Job Deadlines                    
        list<ZVP_JobDeadline__c> jobDeadlines = [
            select Id, Name,ZVP_Deadline_Desc__c, ZVP_DLN_ID__c, ZVP_Dln_DT__c, 
                    ZVP_Job__r.Name, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,
                    ZVP_Job__r.zvp_maildate__c, ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                    ZVP_Job__r.ZVP_Brand__c
                from ZVP_JobDeadline__c 
                where ZVP_Dln_DT__c  >= :startDate
                AND ZVP_Dln_DT__c  <= :endDate
                and  ZVP_DLN_ID__c in ( '80', '50', '85', '53' )
                ORDER BY ZVP_Dln_DT__c ASC, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, ZVP_Deadline_Desc__c ];

        
        for(ZVP_JobDeadline__c jobDeadline : jobDeadlines){
            
            if ( !paramBlue && !jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c){
                            continue;   // Skip Blue
                        }
                        if ( !paramClipp && jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c){
                            continue;   // Skip Clipp
                        }

            deadline dnl = New Deadline();
            dnl.Id = jobDeadline.Id;
            dnl.prodType = 'Blue Env';
            if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c){
                dnl.prodType = 'Clipp';
            }
            switch on jobDeadline.ZVP_DLN_ID__c {
                
                when '85' { //Sig Approved Proof (1,4,5,6,8,E,F,J,K,N,O,Q,V,W,X)   
                     if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c)
                        dnl.Name = 'Clipp Art';
                    else 
                        dnl.Name = 'Sig Art';
                    dnl.Type = 'Art Deadline';
                    dnl.Priority = 'High';
                }
                when '53' {     //PlusOne Approved Proof (I)                           
                    
                    if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c)
                        dnl.Name = 'Clipp Art';
                    else 
                        dnl.Name = 'PlusOne Art';
                    dnl.Type = 'Art Deadline';
                    dnl.Priority = 'High';
                }
                when '80' {     //  Sig LOF (1,4,5,6,8,E,F,J,K,N,O,Q,V,W,X)              
                     if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c)
                        dnl.Name = 'Clipp Ord';
                    else 
                        dnl.Name = 'Sig Ord';
                    dnl.Type = 'Order Deadline';
                    dnl.Priority = 'Medium';
                }
                 when '50' { //PlusOne LOF (I)                                      
                    if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c)
                        dnl.Name = 'Clipp Ord';
                    else 
                        dnl.Name = 'PlusOne Ord';
                    dnl.Type = 'Order Deadline';
                    dnl.Priority = 'Medium';
                }
                when else {
                    
                }
            }
            // if ( !paramClipp){
            //    dnl.Name = dnl.Name.replace('Clipp/', '');
            // }
            dnl.Name += ' - ' + jobDeadline.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c.left(20);
            dnl.Deadline_DateTime = jobDeadline.ZVP_Dln_DT__c;
            
            dnl.Description = 'Job: ' + jobDeadline.ZVP_Job__r.Name + ' Mail Date: ' + jobDeadline.ZVP_Job__r.zvp_maildate__c.format() + ' Market: ' +
                jobDeadline.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c; //+ ' Deadline: ' + jobDeadline.ZVP_Deadline_Desc__c;
            if ( jobDeadline.ZVP_Job__r.ZVP_is_Clipper_Magazine__c)
                dnl.Description += ' - Brand: ' + jobDeadline.ZVP_Job__r.ZVP_Brand__c;
            
            deadlines.add(dnl);
        }
        return deadlines;
 
    }

    public class Deadline {
    @AuraEnabled
    public Id Id { get; set; }
    
    @AuraEnabled
    public String Name { get; set; }
    
    @AuraEnabled
    public Datetime Deadline_DateTime { get; set; }
    
    @AuraEnabled
    public String Description { get; set; }
    
    @AuraEnabled
    public String Type { get; set; }
    
    @AuraEnabled
    public String Priority { get; set; }
    
    @AuraEnabled
    public String prodType { get; set; }

    // Constructor
    public Deadline() {
    }
   
}



}