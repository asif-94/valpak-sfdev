public with sharing class ValpakLoadLeadsController {

// Load Leads VF Controller Class 
public  Lead inputLead;
//public Lead inputLead{get;set;}
  
public Account Franchise{get;set;}
public String strQueueUser{get;set;}
    
public Blob csvFileBody{get;set;} 
public string csvAsString{get;set;} 
public string csvNameString{get;set;} 
public String[] csvFileLines{get;set;}
public Boolean isUpdateLeads{get;set;} 

//public boolean hasDuplicateResult { get; set; }
public String rdOwnerOptionVal {get;set;}
  
private List<Account> lstFran = new List<Account>();    
private List<Group> lstQue = new List<Group>();
Map<String,ZVP_NAIC__c> mapNaic = new Map<String,ZVP_NAIC__c>();
    
public integer Total_Records{get;set;}
public Integer Step_number{get;set;} 
public integer Error_lines{get;set;}
public integer Save_Records{get;set;}
public integer Current_Record{get;set;}

private List<sObject> duplicateRecords;
public integer Leads_saved{get;set;}
    
public class imp_file_Data {

        public String CompanyName {get;set;}
        public String Address {get;set;}
        public String CityName {get;set;}
        public String StateCode {get;set;}
        public String ZipCode {get;set;}
        public String Country {get;set;}
        public String CarrierRoute {get;set;}
        public String FirstName {get;set;}
        public String LastName {get;set;}
        public String Phone {get;set;}
        public String Mobile {get;set;}
        public String Fax {get;set;}
        public String Email {get;set;}
        public String WebSite {get;set;}
        public String Description {get;set;}
        public String Franchise_Id{get;set;}
        public String Title {get;set;}
        public String NAICCode {get;set;}
        public String Category {get;set;}
        public String Subcategory {get;set;}
        public String err_text{get;set;}
        public ID NAIC_ID{get;set;}
        public Integer line_index{get;set;}
        public String EmailCheckerStatus{get;set;}
        public String EmailCheckerReason{get;set;}


        
        public imp_file_Data() {
         line_index = 0;
        }
    
}  

Transient List<imp_file_Data> leadlist{get;set;}   
// public List<imp_file_Data> leadlist{get;set;}   
   
//List<imp_file_Data> lList = getlList();
//List<Lead> lList = [SELECT Name FROM Lead LIMIT 0];
//ApexPages.StandardSetController ssc = new ApexPages.StandardSetController(accountList); 

//public List<imp_file_Data> LeadFileList = new List<imp_file_Data>();  
 /*
public List<imp_file_Data> getlList(){
List<imp_file_Data> l1 = new List<imp_file_Data>();
return l1;
}
*/
 

//--------------------------------------------------------------------------------------------//   
// Default Constructor Class
public ValpakLoadLeadsController(){

    csvFileLines = new String[]{}; 
    leadlist = New List<imp_file_Data>();  
    Error_lines = 0;
    Leads_saved = 0;
    Total_Records = 0;
    Current_Record = 0;
    Step_number = 1;
    Save_Records = 0;       // Save Index Start at
    //rdOwnerOptionVal = '1';        // Default
    
    lstFran = [select id, Name, AccountNumber, ZVP_External_ID__c from Account where type = 'Franchise'
                    limit 10000 ]; 
    lstQue = [Select g.id, g.name From Group g where g.type = 'Queue']; 
    

}    

//ApexPages.StandardSetController ssc = new ApexPages.StandardSetController(leadlist);

//ApexPages.StandardSetController setCon = new ApexPages.StandardSetController();
//public ApexPages.StandardSetController setCon {get;set;}
 /*
    public ApexPages.StandardSetController setCon {
        get {
            if(setCon == null) {
                setCon = new ApexPages.StandardSetController(lList);
              }
            return setCon;
            }
        set;
    }
    
   
    // Initialize setCon and return a list of records
    public List<imp_file_Data> getConLeadList() {
        return (List<imp_file_Data>) setCon.getRecords();
    }

*/

public list<SelectOption> getrdOwnerOptions()
{
    list<SelectOption> options = new list<SelectOption>();
    options.add(new SelectOption('1', 'Franchise Queue'));
    options.add(new SelectOption('2', 'Myself'));
    options.add(new SelectOption('3', 'Other'));

    return options;
}

public PageReference actionOwnerOptChange()
{
       
    OwnerOptSet();    
    return null;
}


public void OwnerOptSet(){
        system.debug('Fran ID: ' + inputLead.zvp_Franchise__c);
        Account fran = [ select id, AccountNumber, Name from Account
                                where id = :inputLead.zvp_Franchise__c ];
        if ( fran == null ) return;
        Franchise = fran;    
        system.debug('Fran Acct: ' + fran ); 
        
         if ( rdOwnerOptionVal == '1' ) {
                       
        for ( group q: lstQue ) {
            if ( q.name.contains(fran.AccountNumber) ){
               system.debug('Fran Queue: ' + q.name); 
               inputLead.OwnerId = q.id; 
               strQueueUser = 'Queue:' + q.name;
               }
        }
        }
        else if (rdOwnerOptionVal == '2' ){
         inputLead.OwnerId = userinfo.getUserId();
         strQueueUser = 'User:' + userInfo.getName();
        }
        else if (rdOwnerOptionVal == '3' ){
         List<User> lusr = [ Select Id, Name, UserName from User where id = :inputLead.OwnerId ];
         if ( lusr.size() > 0 )  
          strQueueUser = 'User:' + lusr[0].Name ;
         else {
         for ( group q: lstQue ) {
            if ( q.id == inputLead.OwnerId )  {
               system.debug('Fran Queue: ' + q.name); 
               strQueueUser = 'Queue:' + q.name;
               }
        }
         }
        }
}        // Opt Set 

//--------------------------------------------------------------------------------------------//   

public void importLeadsFromCSVFile(){
    String[] filelines = new String[]{};
    Total_Records = 0;
    Current_Record = 0;
        if ( leadlist == null )
            leadlist = New List<imp_file_Data>();
         else
            leadlist.clear();
            
        Error_lines = 0;
// Convert File into String        
        try{     
            String hex = EncodingUtil.convertToHex(csvFileBody);
            final Integer bytesCount = hex.length() >> 1;
            String[] bytes = new String[bytesCount];
            for(Integer i = 0; i < bytesCount; ++i)
                bytes[i] =  hex.mid(i << 1, 2);
            csvAsString = EncodingUtil.urlDecode('%' + String.join(bytes, '%'), 'UTF-8');
            csvAsString = csvAsString.replaceall('[^\\x00-\\x7F]', '');
         }   
        catch (Exception e)         {
        ApexPages.Message errorMessage = new ApexPages.Message(ApexPages.severity.ERROR, e.getMessage() + 
         'An error has occured while Convert Data into String. may have some Invalid Non Ascii Charecters in the file' );
         ApexPages.addMessage(errorMessage); 
        }
// Now load the Data into List 
    String[] dataLine = new String[]{};  

        try{
             filelines =  safeSplit(csvAsString, '\n'); 
         if ( filelines.size() == 0)
          {
             filelines =  safeSplit(csvAsString, '\n'); 
              System.debug('## Safe Split Data Returned ' + filelines.size() + ' lines...');
          }
        for(Integer i=1;i<filelines.size();i++){
            Current_Record = i;
         Total_Records++;
         imp_file_Data fileObj = new imp_file_Data() ;
     
         System.debug('## File Line ' + i + ' Data:'+  + filelines[i] );
         if (filelines[i].replaceAll(',','').trim().length() == 0) continue; 
         dataLine = filelines[i].split(',');

          System.debug('## Data Row ' + i + ' Data:' + DataLine );
        // system.debug('Map Fields:' + i + ':' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
             fileObj.CompanyName = dataLine[0] ;
             fileObj.Address = dataLine[1] ;
             fileObj.CityName = dataLine[2] ;
             fileObj.StateCode = dataLine[3] ;
             fileObj.ZipCode = dataLine[4] ;
             fileObj.Country = dataLine[5] ;
             fileObj.CarrierRoute = dataLine[6] ;
             fileObj.FirstName = dataLine[7] ;
             fileObj.LastName = dataLine[8] ;
             fileObj.Phone = dataLine[9] ;
             fileObj.Mobile= dataLine[10] ;
             fileObj.Fax = dataLine[11] ;
             fileObj.Email = dataLine[12] ;
             fileObj.WebSite = dataLine[13] ;
             fileObj.Description = dataLine[14] ;
             fileObj.Franchise_id = dataLine[15] ;
             fileObj.Title = dataLine[16] ;
             fileObj.NAICCode = dataLine[17] ;
             fileObj.Category = dataLine[18] ;
             fileObj.Subcategory = dataLine[19] ;
             fileObj.EmailCheckerStatus = dataLine[20].toUpperCase() ;
             fileObj.EmailCheckerReason = dataLine[21] ;
             fileobj.line_index = Total_Records;
             
            leadlist.add(fileObj);
          
         }    // for all Data Lines
                 
        }   
        catch (Exception e)         {
         ApexPages.Message errorMessage = new ApexPages.Message(ApexPages.severity.ERROR,
         'An error has occured while importing data Please make sure input csv file is correct' );
         ApexPages.addMessage(errorMessage); 
          
          ApexPages.Message errorMessage2 = new ApexPages.Message(ApexPages.severity.ERROR, 
          'First line of the csv file should be the same column order as given in Template.'); 
         ApexPages.addMessage(errorMessage2);      

          ApexPages.Message errorMessage3 = new ApexPages.Message(ApexPages.severity.ERROR, 
          'Use this Template only. Link on First Page on the Load Leads Page'); 
         ApexPages.addMessage(errorMessage3);   

        ApexPages.Message errorMessage4 = new ApexPages.Message(ApexPages.severity.ERROR, 
          'Data Error Occured on Line Data: '   +  dataLine   ); 
          Error_lines = Current_Record;
          Total_Records = filelines.size() - 1;
         ApexPages.addMessage(errorMessage4);
        system.debug('Error at Split: Curr:' + Current_Record + 'Tot:' +  Total_Records);
         }  
          
          
           csvFileBody = null;
           csvAsString = null;
        
        if ( Error_lines > 0)
            return;

// Validate NAIC Codes          
          for ( ZVP_NAIC__c z: [ Select z.Id , z.ZVP_Category2__c, z.ZVP_Category1__c, z.NAIC__c  From ZVP_NAIC__c z ] )
            mapNaic.put(z.NAIC__c, z);

          for (imp_file_Data fileObj : leadlist){
             //system.debug('Validate Data:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
                    if ( Util.isBlank(fileObj.Franchise_id))
                      fileObj.err_text = 'Err: Franchise ID is Required in File';
                    else if ( Franchise.AccountNumber <> fileObj.Franchise_id )
                      fileObj.err_text = 'Selected Franchise:' + Franchise.AccountNumber +
                                           ' does not match the Franchise:' + fileObj.Franchise_id + ' in the File' ;
                    else if ( Util.isBlank(fileObj.CompanyName))
                      fileObj.err_text = 'Err: Company Name missing';
                    else if ( Util.isBlank(fileObj.LastName))
                      fileObj.err_text = 'Err: Last Name missing';                      
                    else if (! Util.isBlank(fileObj.NAICCode)){
                        ZVP_Naic__c z = mapNaic.get(fileObj.NAICCode);
                        if (z != null) {
                        fileObj.Naic_ID = z.id;
                        fileObj.Category = z.ZVP_Category1__c;
                        fileObj.Subcategory = z.ZVP_Category2__c;
                        }        // Naic Object Found
                       if ( fileObj.Naic_ID == Null)
                         fileObj.err_text = 'Err: NAIC Code not Found';
                    }        // NAIC
  
                    if (!Util.isblank(fileObj.err_text) ){
                    system.debug('Error:' + fileObj.err_text + fileobj );
                    Error_lines++;
                    }
                        
                                           
          }        // For Lead Lines
          mapNaic.clear();
       
         } 
//--------------------------------------------------------------------------------------------//   
         
    
public Lead getinputLead() {
      if(inputLead == null) inputLead = new Lead();
      if (lstFran.size() == 1){        // Only One Franchise
        Franchise = lstFran[0];
        inputLead.zvp_Franchise__c = lstFran[0].id;        // 1st Franchise ID
        for ( group q: lstQue ) {
            if ( q.name.contains(lstFran[0].AccountNumber) )
               inputLead.OwnerId = q.id; 
        }
       }       // Fran List
      else
         inputLead.OwnerId = userinfo.getUserId();            // Default Current User
      //lstFran.clear();
      //lstQue.clear();
      
      return inputLead;
   }
    
//--------------------------------------------------------------------------------------------//   
    
 public PageReference step1() {
      Step_number = 1;
      return Page.ValpakLoadLeadsFromCSV;
   }

// Load the Leads File

   public PageReference step2() {
      
      if ( rdOwnerOptionVal == null ){
         ApexPages.Message errorMessage = new ApexPages.Message(ApexPages.severity.ERROR,
         'Choose one Radiobutton Option from Franchise Queue/Myself/Other.' );
         ApexPages.addMessage(errorMessage); 
         return null;
      }
      
      if ( csvNameString == null ){
        ApexPages.Message errorMessage = new ApexPages.Message(ApexPages.severity.ERROR,
         'Choose the Lead List file using Browse button before Click Load File.' );
         ApexPages.addMessage(errorMessage); 
         return null;
      }
      if ( csvNameString.contains('.csv') == false ){
        ApexPages.Message errorMessage = new ApexPages.Message(ApexPages.severity.ERROR,
         'Leads file must be in CSV Format.' );
         ApexPages.addMessage(errorMessage); 
         return null;
      }
      OwnerOptSet();
      importLeadsFromCSVFile();
      system.debug('2.Lead List Size:' + leadlist.size());
      system.debug('2. Lead List:' + leadlist);
      if ( Error_lines == 0 ){
       LoadLeadData_inBkgJob();
       Step_number = 3;            // 3rd Step   
      }
      else 
       Step_number = 2;            // 2nd Step

      return Page.ValpakLoadLeadsFromCSV;
      
   }

public void LoadLeadData_inBkgJob(){
    
    integer load_num = 1;    
    string load_num_str = '';
// Find the Previous Load Key Numbers and See if any Then give next List#    
    AggregateResult[] groupedResults  = [SELECT MAX(ZVP_Data_Load_ID__c)loadid FROM Lead
                                        where zvp_franchise__c = :inputLead.ZVP_Franchise__c
                                            and LeadSource = 'Lead List' 
                                            and CreatedDate = Today ];
    system.debug('max grp:' + groupedResults);                                            
    String NewLoadKey = (string) groupedResults[0].get('loadid');
    
    if ( NewLoadKey <> null ){
      load_num_str = NewLoadKey.right(1);
      if ( load_num_str.isAlphanumeric()) load_num = integer.valueof(load_num_str);
      load_num++;
    }
    
    NewLoadKey = Franchise.AccountNumber + '-' + Datetime.now().format('yyyyMMdd') + '-' + 'L' + load_num;  
    system.debug('New Load Key: ' + NewLoadKey  );
    system.debug('New Load # #: ' + load_num );
    
   List<Lead> insLead = new List<Lead>();
   integer loop_index = 0;
   integer rec_counter = 0;

      system.debug('Load Start:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());


            if (isUpdateLeads == true ) {           // Update Lead Status for Email Matched
                    Map<String, imp_file_Data> badleads = new Map<String, imp_file_Data>();
// Find all Unconverted Leads for the Franchise and flag Bounced Date, Reason if file has Bad Email
                    List<Lead> lstFranLeads = [select id, company, Email from Lead 
                                                where zvp_franchise__c = :inputLead.ZVP_Franchise__c
                                                and Email != null 
                                                and isConverted = false 
                                                and EmailBouncedReason = null
                                                limit 30000];
                // Collect to All Bad Email to Map for Quick Read                                                
                        for (imp_file_Data leadLine : leadlist) {
                         rec_counter++;
                         if ( Util.isBlank(leadLine.email) ) continue;
                         if ( !leadLine.EmailCheckerStatus.contains('BAD') ) continue;                       
                         badleads.put(leadLine.email,leadLine );
                        }               // All Bad Email Lines

                        for (Lead l : lstFranLeads ) { 
                            if ( badleads.get(l.Email) != null ) {
                                l.EmailBouncedDate = System.now();
                                l.EmailBouncedReason = badleads.get(l.Email).EmailCheckerReason;
                                insLead.add(l);
                            }       // Email Match
                         }      // for All Existing Leads

                }
            else        // Actual Load Lead Data
                {
                for (imp_file_Data leadLine : leadlist) {
                    rec_counter++;
                 Lead l = New Lead();
            system.debug('Add lead: ' + rec_counter + ' ' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
            if ( leadLine.email.contains('@click2sell') ) continue; // Don't load click 2 sell Email Address Leads
            l.Company = leadLine.CompanyName;
            l.lastname = leadLine.LastName;
            l.firstname = leadLine.firstname;
            l.phone = leadLine.phone;
            l.MobilePhone = leadLine.mobile;
            l.fax = leadLine.fax;
            l.email = leadLine.email;
            l.street = leadLine.address;
            l.city = leadLine.cityName;
            l.state = leadLine.stateCode;
            l.postalcode = leadLine.zipcode;
            l.country = leadLine.country;
            l.LeadSource = 'Lead List';
            l.description = leadLine.description; 
            l.Title = leadLine.Title;
            l.ZVP_Carrier_Route__c = leadLine.CarrierRoute;
            l.Website = leadLine.Website;
            l.zvp_NAIC__c = leadLine.NAIC_id; 
            l.ZVP_VIC_Category1__c  = leadLine.Category ;
            l.ZVP_VIC_Category2__c  = leadLine.SubCategory ;
            l.zvp_franchise__c = inputLead.ZVP_Franchise__c;
            l.OwnerId =  inputLead.OwnerId;
            l.ZVP_Legacy_ID__c = Franchise.AccountNumber + Datetime.now().format('yyyyMMdd') + '-' + leadLine.line_index;
            l.ZVP_Data_Load_ID__c = NewLoadKey ;
            
        
            
            insLead.add(l);
            }        // for all lines 
        }       // Update leads Check Box
        
        
// Call Apex Batch Job with Passing all the Leads List        
// Now call Bkg Job Class to Process this Data
        Total_Records = insLead.size();
    if (insLead.size() > 0) {
         LoadLeadBatch db = new LoadLeadBatch(insLead);
        Database.executeBatch(db);
     }          // Lead Found to Load
       
}       // Load Method

/*
// Save the Leads 
 public PageReference step3() {
      system.debug('3. Lead List Size:' + leadlist.size());
      system.debug('3. Lead List:' + leadlist);
    SaveLeads();
    //return Page.ValpakLoadLeadsFromCSV3;
    if ( Save_Records >= total_records )
        Step_number = 3;            // 3rd Step
    else
        Step_number = 2;            // Back to Step2

      return Page.ValpakLoadLeadsFromCSV;
    
   }        // Step 3

public void SaveLeads(){

   this.duplicateRecords = new List<sObject> ();
   List<Lead> insLead = new List<Lead>();
   integer loop_index = 0;
   integer rec_counter = 0;

      system.debug('Load Start:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
      for (Integer i = Save_Records; i < total_records ; i++) {
        rec_counter++;
        imp_file_Data leadLine = leadlist[i];
        Lead l = New Lead();
        system.debug('Add lead: ' + i + ' ' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
        l.Company = leadLine.CompanyName;
        l.lastname = leadLine.LastName;
        l.firstname = leadLine.firstname;
        l.phone = leadLine.phone;
        l.MobilePhone = leadLine.mobile;
        l.fax = leadLine.fax;
        l.email = leadLine.email;
        l.street = leadLine.address;
        l.city = leadLine.cityName;
        l.state = leadLine.stateCode;
        l.postalcode = leadLine.zipcode;
        l.country = leadLine.country;
        l.LeadSource = 'Lead List';
        l.description = leadLine.description; 
        l.Title = leadLine.Title;
        l.ZVP_Carrier_Route__c = leadLine.CarrierRoute;
        l.Website = leadLine.Website;
        l.zvp_NAIC__c = leadLine.NAIC_id; 
        l.ZVP_VIC_Category1__c  = leadLine.Category ;
        l.ZVP_VIC_Category2__c  = leadLine.SubCategory ;
        l.zvp_franchise__c = inputLead.ZVP_Franchise__c;
        l.OwnerId =  inputLead.OwnerId;
        l.ZVP_Legacy_ID__c = Franchise.AccountNumber + Datetime.now().format('yyyyMMdd') + '-' + leadLine.line_index;
        l.ZVP_Data_Load_ID__c = Franchise.AccountNumber + '-' + Datetime.now().format('yyyyMMdd') + '-' + 'L1';
            
        insLead.add(l);
        if ( rec_counter == 3) break;        // Save every 300 Records as one set
        }        // for all lines 
        
        if (insLead.size() == 0)
            return ;
            
        loop_index = 0;
        system.debug('Before Save:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
        List<Database.SaveResult>  saveResults = Database.insert(insLead, false);
        system.debug('After Save:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
        for (Database.SaveResult saveResult : saveResults) {
         system.debug('Save Results Loop:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
                                if (!saveResult.isSuccess()) {
                                        for (Database.Error error : saveResult.getErrors()) {
                                                // If there are duplicates, an error occurs
                                                // Process only duplicates and not other errors 
                                                //   (e.g., validation errors)
                                                if (error instanceof Database.DuplicateError) {
                                                       leadlist[Save_Records +loop_index].err_text = 'Duplicate Lead'; 
                                                        // Handle the duplicate error by first casting it as a 
                                                        //   DuplicateError class
                                                        // This lets you use methods of that class 
                                                        //  (e.g., getDuplicateResult())
                                                        Database.DuplicateError duplicateError =
                                                        (Database.DuplicateError) error;
                                                        Datacloud.DuplicateResult duplicateResult =
                                                        duplicateError.getDuplicateResult();

                                                        // Display duplicate error message as defined in the duplicate rule
                                                        //           ApexPages.Message errorMessage = new ApexPages.Message(
                                                        //                   ApexPages.Severity.ERROR, 'Duplicate Error: ' + 
                                                        //                   duplicateResult.getErrorMessage());
                                                        //           ApexPages.addMessage(errorMessage);

                                                        // Get duplicate records


                                                        // Return only match results of matching rules that 
                                                        //  find duplicate records
                                                        Datacloud.MatchResult[] matchResults =
                                                        duplicateResult.getMatchResults();

                                                        // Just grab first match result (which contains the 
                                                        //   duplicate record found and other match info)
                                                        Datacloud.MatchResult matchResult = matchResults[0];

                                                        Datacloud.MatchRecord[] matchRecords = matchResult.getMatchRecords();

                                                        // Add matched record to the duplicate records variable
                                                        for (Datacloud.MatchRecord matchRecord : matchRecords) {
                                                                System.debug('MatchRecord: ' + matchRecord.getRecord());
                                                                this.duplicateRecords.add(matchRecord.getRecord());
                                                        }
                                                        this.hasDuplicateResult = !this.duplicateRecords.isEmpty();
                                                } // Duplicate Error
                                                else {
                                                        leadlist[Save_Records+loop_index].err_text = error.getMessage();
                                                       // apexpages.addmessage(new Apexpages.Message(ApexPages.Severity.Error,
                                                       //                                 error.getMessage()));

                                                } // Other Error 
                                        } // Some Insert Error

                                } // Lead Success
                                else { Leads_saved++; }
                            loop_index++;        
                        } // For all Leads Upsert Results
                       Save_Records = Save_Records +  rec_counter;
       
}        // Save leads
 

    
 public PageReference stepexport() {
      return Page.ValpakLoadLeadsFromCSVExport;
   }
   */    
   
   // This method cancels the wizard, and returns the user to the 
   // Lead tab
    public PageReference cancel() {
            //PageReference leadPage = new ApexPages.StandardController(lead).view();
            Step_Number = 1;
            PageReference leadPage = new PageReference('/00Q/o');
            leadPage.setRedirect(true);
            return leadPage ; 
            
    }
    
    

   
   
   
    public List<imp_file_Data> getErrleadlist() {
//       system.debug('err. Lead List Size:' + leadlist.size());
       
        Integer errCount = 0;
        List<imp_file_Data> errl = new List<imp_file_Data>();
        if ( leadlist == null ) return errl ;
        for ( imp_file_Data ll: leadlist){
        if ( !util.isBlank(ll.err_text) ) { 
            system.debug('Err Line:' + ll);
          errl.add(ll);  
          errCount++;
          if ( errCount == 200 ) break; // Show only 200 max error Lines
          }     // Error Lines
         }    // for list
        return errl;
    }    // get Errors List
 /*        
    public String getTemplateFilestring() {
       string teststring = 'LoadLeads_TemplateFile';
       return teststring ;
    }
   */          
//--------------------------------------------------------------------------------------------//   

public static List<String> safeSplit(String inStr, String delim){
    Integer regexFindLimit = 100;
    Integer regexFindCount = 0;
    
    List<String> output = new List<String>();
    
    Matcher m = Pattern.compile(delim).matcher(inStr);
    
    Integer lastEnd = 0;

    while(!m.hitEnd())
    {
        while(regexFindCount < regexFindLimit && !m.hitEnd())
        {
            if(m.find())
            {
                output.add(inStr.substring(lastEnd, m.start()));  
                lastEnd = m.end();
            }
            else
            {
                output.add(inStr.substring(lastEnd));
                lastEnd = inStr.length();
            }
            
            regexFindCount++;
            if (Limits.getLimitCpuTime() - Limits.getCpuTime() <= 100) break;
            }

        // Note: Using region() to advance instead of substring() saves 
        // drastically on heap size. Nonetheless, we still must reset the 
        // (unmodified) input sequence to avoid a 'Regex too complicated' 
        // error.
        m.reset(inStr);        
        m.region(lastEnd, m.regionEnd());
        
        regexFindCount = 0;
    }
    
    return output;
}

          
}