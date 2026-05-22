/**
 * Created by akantipu on 12/11/2019.
 */

public with sharing class FranchiseBillingTransition_loadarbal_q implements Queueable,  Database.AllowsCallouts {



        private List<FranchiseBillingTransition.arbalanceInfo> arbalance;
        private ID franchiseid;
        private String selectedTab;
        private String selectedItem;

        public FranchiseBillingTransition_loadarbal_q(Id franchiseid, String selectedTab,
                                                    String selectedItem,
                                            List<FranchiseBillingTransition.arbalanceInfo> arbalance) {
            this.arbalance = arbalance;
            this.franchiseid = franchiseid;
            this.selectedTab = selectedTab;
            this.selectedItem = selectedItem;


        }

        public void execute(QueueableContext context) {

            system.debug(' q franchiseid:' + this.franchiseid );
            system.debug(' q selectedTab:' + this.selectedTab );
            system.debug(' q selectedItem:' + this.selectedItem );
            system.debug(' q arbalance :' + this.arbalance );

            List<FranchiseBillingTransition.arbalanceInfo> arbalance_0 = New List<FranchiseBillingTransition.arbalanceInfo>();
            List<FranchiseBillingTransition.arbalanceInfo> arbalance_remain = New List<FranchiseBillingTransition.arbalanceInfo>();

            ID jobID;
            if (this.arbalance!= null && this.arbalance.size() > 0 ){
                arbalance_0.add(this.arbalance[0]);
                FranchiseBillingTransition.loadarbal_Now(this.franchiseid, this.selectedTab, this.selectedItem, arbalance_0);
                arbalance_remain = this.arbalance;
                arbalance_remain.remove(0)  ; // Remove First Record
            }

            if ( Limits.getQueueableJobs() < 50 && arbalance_remain != null && arbalance_remain.size() > 0){
                FranchiseBillingTransition_loadarbal_q LoadARBalance2  = new FranchiseBillingTransition_loadarbal_q( franchiseid,  selectedTab,
                selectedItem, arbalance_remain);
                jobID = System.enqueueJob(LoadARBalance2);
            }



        }

    }