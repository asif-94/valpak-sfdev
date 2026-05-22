/**
 * Created by akantipu on 6/1/2020.
 */

public without sharing class BatchUpdate_Quotes_Distribution implements Database.batchable<SObject> {

        public string query;
        public Set<Id> qtIds;
        public string source;
        Public Set<Id> slhIds;


        public string query1 = 'select Id, OwnerId,  Owner.IsActive, Name, SBQQ__StartDate__c, SBQQ__Type__c, SBQQ__Status__c, ' +
                ' ( Select Id from SBQQ__LineItems__r) ' +
                ' from SBQQ__Quote__c where  ' +
                ' Id in :qtIds and SBQQ__Status__c  in ( \'Draft\', \'Manager Review\', \'Approved\'  )' ;

        public BatchUpdate_Quotes_Distribution() {

        }
        public BatchUpdate_Quotes_Distribution(String src, Set<Id> ids, Set<Id> sIds) {

            query = query1;
            qtIds = ids;
            source = src;
            slhIds = sIds;

        }

        public Database.QueryLocator start(Database.BatchableContext BC) {
            system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }

        public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstQts ) {
            Set<Id> chgIds = new Set<Id>();
            List<SBQQ__QuoteLine__c> lstQlUpd = New List<SBQQ__QuoteLine__c>();

            /*  Commented to NOT Send Alert to Sales Rep anymore for Mail Date Changes
            // Non Draft Send Notification and done
            if ( lstQts[0].SBQQ__Status__c <> 'Draft' ){
                if (  lstQts[0].Owner.IsActive == true) {
                    Util.sendAlert('ZVP_Quote_Distribution_Update',
                            lstQts[0].OwnerId,
                            lstQts[0].Name + ' need your Attention',
                            source + ' affected this quote, so validate distribution. This may affect commissions. ',
                            lstQts[0].Id );
                }

                return ;
            } // Non Draft
            */
            
            //-------------------MAIN Process to Update QL Data --------------------//
            Set<Id> qIds = CPQ_Utils.getIdSetFromList(lstQts,'Id');
            List<SBQQ__QuoteLine__c> lstQtLines = [select Id, SBQQ__StartDate__c, SBQQ__EndDate__c,
                    SBQQ__ProductCode__c,  ZVP_Distribution_Type__c,
                    ZVP_StartDateFromDistribution__c, SBQQ__Quantity__c, ZVP_Print_Dist_Qty__c,
                    ZVP_Sales_Line_Header__c , SBQQ__RequiredBy__c
                    from SBQQ__QuoteLine__c
                where SBQQ__Quote__c in :qIds
            order by SBQQ__Number__c ];
            Set<Id> qlslhIds = CPQ_Utils.getIdSetFromList(lstQtLines,'ZVP_Sales_Line_Header__c');

            // for Deleted Job NTA's , Delete Job NTA Selections (Dist), so Aggr Data will be Accurate
            // This Step Will Happen only when Job NTAs Deleted
            if ( source == 'Delete JobNTA(s)') {

                List<ZVP_Job_NTA_Selection__c> deljnSels = [select Id, ZVP_Dist_Delete__c
                from ZVP_Job_NTA_Selection__c
                where ZVP_Dist_Delete__c = true     // Flag Indicates That Job, JobNTA got Delete Flag
                and ZVP_Sales_Line_Header__c in :slhIds
                and ZVP_Sales_Line_Header__c in :qlslhIds];
                if ( deljnSels.size() > 0){
                    system.debug('Del JN Selection:' + deljnSels);
                    delete deljnSels;       // Delete Job NTA Selection First
                }


            }
            // This Step will takecare to Update Qty, Mail Date for Each QT Lines that affected.
            // Process Each QT --------------------------------------
            for ( SBQQ__Quote__c qt: lstQts){

            // Process the Local Aggrigates and Update to Local Line Date, Qty
            List<AggregateResult> agrDistJct = [ select   ZVP_Quote_Line__c,
                        Sum( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Qty__c  ) Qty,
                        min( ZVP_Job_NTA_Selection__r.ZVP_Mail_Date__c) minmd,
                        max( ZVP_Job_NTA_Selection__r.ZVP_Mail_Date__c) maxmd
                from ZVP_Distribution_QL_Junction__c
                where ZVP_Quote_Line__r.SBQQ__Quote__c in :qIds
                and ZVP_Quote_Line__r.ZVP_Sales_Line_Header__c in :slhIds
                and ZVP_Insert_Type__c = 'Local'
                group by ZVP_Quote_Line__c];
                system.debug('Dist Local Agr:' + agrDistJct);
                for(AggregateResult aggdist : agrDistJct){
                    id QlParentId = (Id) aggdist.get('ZVP_Quote_Line__c');
                    Decimal distQty = (Decimal) aggdist.get('Qty');
                    for ( SBQQ__QuoteLine__c ql: lstQtLines) {
                        if ( ql.SBQQ__RequiredBy__c == QlParentId && ql.ZVP_Distribution_Type__c == 'Local'){
                            ql.ZVP_Print_Dist_Qty__c = distqty;         // Update Print Dist Qty
                            ql.SBQQ__StartDate__c = (Date) aggdist.get('minmd');
                            ql.ZVP_StartDateFromDistribution__c = (Date) aggdist.get('minmd');
                            ql.ZVP_EndDateFromDistribution__c = (Date) aggdist.get('maxmd');
                            ql.SBQQ__EndDate__c = (Date) aggdist.get('maxmd');
                            system.debug('QL Local:' + ql);
                            chgIds.add(ql.id);
                        }

                    } /// QL

                } // Aggr

                // Process the Outbound Aggrigates and Update to Local Line Date, Qty
                agrDistJct = [ select   ZVP_Quote_Line__c,
                        Sum( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Qty__c  ) Qty,
                        min( ZVP_Job_NTA_Selection__r.ZVP_Mail_Date__c) minmd,
                        max( ZVP_Job_NTA_Selection__r.ZVP_Mail_Date__c) maxmd
                from ZVP_Distribution_QL_Junction__c
                where ZVP_Quote_Line__r.SBQQ__Quote__c in :qIds
                and ZVP_Quote_Line__r.ZVP_Sales_Line_Header__c in :slhIds
                and ZVP_Insert_Type__c = 'Outbound'
                group by ZVP_Quote_Line__c];
                system.debug('Dist Outbound Agr:' + agrDistJct);
                for(AggregateResult aggdist : agrDistJct){
                    id QlParentId = (Id) aggdist.get('ZVP_Quote_Line__c');
                    Decimal distQty = (Decimal) aggdist.get('Qty');
                    for ( SBQQ__QuoteLine__c ql: lstQtLines) {
                        if ( ql.SBQQ__RequiredBy__c == QlParentId && ql.ZVP_Distribution_Type__c == 'Outbound'){
                            ql.ZVP_Print_Dist_Qty__c = distqty;         // Update Print Dist Qty
                            ql.SBQQ__StartDate__c = (Date) aggdist.get('minmd');
                            ql.ZVP_StartDateFromDistribution__c = (Date) aggdist.get('minmd');
                            ql.ZVP_EndDateFromDistribution__c = (Date) aggdist.get('maxmd');
                            ql.SBQQ__EndDate__c = (Date) aggdist.get('maxmd');
                            system.debug('QL Outbound:' + ql);
                            chgIds.add(ql.id);
                        }

                    } /// QL

                } // Aggr

            }   // All Qts




            // Update QL Data to Parent Lines by SLH

            for ( SBQQ__QuoteLine__c  ql: lstQtLines) {
                if ( ql.ZVP_Sales_Line_Header__c == null ||
                        ql.SBQQ__ProductCode__c == 'Digital_Package' )
                    continue;       // Skip Non SLH or Dig Pack Lines

                if ( slhIds.contains(ql.ZVP_Sales_Line_Header__c) == false)
                       Continue;       // Only Process QLs related to SLH

                Date edd = null;
                ql.SBQQ__Quantity__c = 0;
                ql.ZVP_Print_Dist_Qty__c = 0;
                    // Add Local + Outbound Lines to Parent Line and Find Earliest Start Date 
                    for ( SBQQ__QuoteLine__c  qlsub: lstQtLines ) {
                        if ( qlsub.SBQQ__RequiredBy__c == ql.id &&
                        ( qlsub.ZVP_Distribution_Type__c == 'Local' || qlsub.ZVP_Distribution_Type__c == 'Outbound') )  {
                         ql.SBQQ__Quantity__c += qlsub.SBQQ__Quantity__c;
                         ql.ZVP_Print_Dist_Qty__c += qlsub.ZVP_Print_Dist_Qty__c;
                         if ( edd == null || qlsub.SBQQ__StartDate__c < edd)
                             edd = qlsub.SBQQ__StartDate__c;
                         chgIds.add(ql.id);
                     }
                   }    // QL Child
                   ql.SBQQ__StartDate__c = edd;
                   ql.ZVP_StartDateFromDistribution__c = edd;
                   chgIds.add(ql.id);       // Parent Line Changed
                    // Update Parent Line , If any (Wraper Bundle)
                    for ( SBQQ__QuoteLine__c  qlpar: lstQtLines ) {
                        if ( qlpar.id == ql.SBQQ__RequiredBy__c ){
                            qlpar.SBQQ__StartDate__c = edd;
                            qlpar.ZVP_StartDateFromDistribution__c = edd;
                            chgIds.add(qlpar.id);
                        }
                    }    // QL Child

                }       // QL

                // Now Add to List of Upated Records to save
            for ( SBQQ__QuoteLine__c  ql: lstQtLines ) {
                if ( chgIds.contains(ql.id))
                    lstQlUpd.add(ql);
            }

            // Update the Data with Save From Dist so it will Keep Dates and Qty
                QuoteLineTriggerHandler.SaveFromDistribution = true;
                //SBQQ.TriggerControl.disable();
                try {
                    system.debug('QL Dist Update:' + lstQtLines);
                    update lstQlUpd;      // Update QLs
                }catch(Exception e){
                    Util.sendMail('salesforceCRM@valpak.com', 'QT Dist Update - ' + lstQts[0].Name,
                            source + ' affected this quote and failed to Update Distribution to QL, so validate distribution.'
                                    + '\n' + e.getMessage() );
                } finally {
                    // SBQQ.TriggerControl.enable();
                }


        }   // End of Execution

        public void finish(Database.BatchableContext BC) {

            System.debug('Finish process Started');
        }

    }