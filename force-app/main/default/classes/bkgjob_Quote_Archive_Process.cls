/**
 * Created by akantipu on 5/20/2020.
 * 3/2/22 - Dele Qts/Oppt and SLH for Non-Accepted QT Older than 60 Days Not Tocuhed within 15 Days
 * 4/16/25: Delete/Archive Quotes/Opportunities that Quote Start is Null 
 */

    public without sharing class bkgjob_Quote_Archive_Process implements Database.batchable<SObject> {

        public string query;
        public date  archive_date;
        public Integer NotModified_Days = 15;

        public string query1 = 'select Id, Name, SBQQ__StartDate__c, SBQQ__Type__c, SBQQ__Status__c,  SBQQ__Opportunity2__c, ' +
                ' SBQQ__Primary__c, SBQQ__Opportunity2__r.StageName ' +
                ' from SBQQ__Quote__c where SBQQ__Status__c != \'Accepted\' ' +
                ' and ( SBQQ__StartDate__c <= :archive_date or SBQQ__StartDate__c = null ) ' +
                ' and ZVP_Days_since_last_Modified__c >= :NotModified_Days ';     
            

        public bkgjob_Quote_Archive_Process() {
            archive_date = system.today().addDays(-60);     // 60 Days Old Start Date 
            query = query1;
        }
        public bkgjob_Quote_Archive_Process(Integer archive_days, Integer NotModified_Days) {
            NotModified_Days = NotModified_Days;
            archive_date = system.today().addDays(archive_days);       // Test Days
            query = query1;
        }

        public Database.QueryLocator start(Database.BatchableContext BC) {
            system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }

        public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstQts ) {
            Archive_Quotes(lstQts);
        }
        public void Archive_Quotes( List<SBQQ__Quote__c> lstQts ) {
            // Delete QT/Opt and SLH If Not Used in Other QLs
            Set<Id> optIds = CPQ_Utils.getIdSetFromList(lstQts,'SBQQ__Opportunity2__c');
            Set<Id> qtIds = CPQ_Utils.getIdSetFromList(lstQts,'Id');
            List<SBQQ__QuoteLine__c> lstQls = [ select id, Name, ZVP_Sales_Line_Header__c
                        from SBQQ__QuoteLine__c where SBQQ__Quote__c  in :qtIds ];
            Set<Id> slhIds = CPQ_Utils.getIdSetFromList(lstQls,'ZVP_Sales_Line_Header__c');
            Set<Id> qlIds = CPQ_Utils.getIdSetFromList(lstQls,'Id');
 
            CPQ_NTASelectionHandler.deleteDistOnQuoteLineDelete(slhIds,qlIds );

            // Delete Opnly Non Closed Won Opprtunities, so we don;t loose Other QTs that are Accepted for this Oppt
            delete [ select Id from  Opportunity where id in :optIds
                        and IsWon = false];
            delete [select Id from echosign_dev1__SIGN_Agreement__c where ZVP_Quote__c in :qtIds];  // Del Agreements
            delete [select Id from sbaa__Approval__c  where Quote__c  in :qtIds];    // Del Approvals
            delete [ select Id from  SBQQ__Quote__c where id in :qtIds];

            /*
            // Cancel Quote and Stale Oppt
            Set<Id> optIds = CPQ_Utils.getIdSetFromList(lstQts,'SBQQ__Opportunity2__c');
            List<Opportunity> lstOppt = [select Id, Name, StageName, ZVP_Reason__c , SBQQ__PrimaryQuote__c
                                                    from Opportunity
                                            where id in :optIds];
            for ( SBQQ__Quote__c qt: lstQts){
                // If No Oppt to Quote it is Bad Data so Cancel Quote
                if ( qt.SBQQ__Opportunity2__c == null ) {
                    qt.SBQQ__Status__c = 'Cancelled';
                    qt.SBQQ__Primary__c = false;
                }
                    // Oppt Found Then Check Oppt Status and Decided
                else {
                    for ( Opportunity o: lstOppt){
                        if ( o.id == qt.SBQQ__Opportunity2__c) {
                            if ( o.StageName == 'Closed Won' || o.StageName == 'Closed Lost') {
                                qt.SBQQ__Opportunity2__c = null;        // Quote Link
                                qt.SBQQ__Status__c = 'Cancelled';
                                qt.SBQQ__Primary__c = false;

                                if ( qt.id == o.SBQQ__PrimaryQuote__c)      // Curr Qt is Primary QT
                                    o.SBQQ__PrimaryQuote__c = null; // remove QT link in
                            }
                            else {
                                qt.SBQQ__Status__c = 'Cancelled';
                                qt.SBQQ__Primary__c = false;

                                o.StageName = 'Closed Lost';
                                o.ZVP_Reason__c = 'Stale Quote';

                                if ( qt.id == o.SBQQ__PrimaryQuote__c)      // Curr Qt is Primary QT
                                    o.SBQQ__PrimaryQuote__c = null; // remove QT link in

                            }
                        }       // Qt's Oppt
                    }   // Oppts
                }

            }   // Qts



            SBQQ.TriggerControl.disable();
            try {
                Update lstQts;
                update lstOppt;
            } finally {
                SBQQ.TriggerControl.enable();
            }
            */
        }   // End of Execution

        public void finish(Database.BatchableContext BC) {

            System.debug('Finish process Started');
        }
        

    }