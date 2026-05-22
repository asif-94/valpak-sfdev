/**
 * Created by akantipu on 2/10/2020.
 */

    public with sharing class FranchiseBillingTransition_loadCont_q implements Queueable,  Database.AllowsCallouts {



        private List<FranchiseBillingTransition.contactInfo> continfo;
        private ID franchiseid;
        private String selectedTab;
        private String selectedItem;

        public FranchiseBillingTransition_loadCont_q(Id franchiseid, String selectedTab,
                String selectedItem,
                List<FranchiseBillingTransition.contactInfo> continfo) {
            this.continfo = continfo;
            this.franchiseid = franchiseid;
            this.selectedTab = selectedTab;
            this.selectedItem = selectedItem;


        }

        public void execute(QueueableContext context) {

            system.debug(' q franchiseid:' + this.franchiseid );
            system.debug(' q selectedTab:' + this.selectedTab );
            system.debug(' q selectedItem:' + this.selectedItem );
            system.debug(' q Contact Info :' + this.continfo );

             FranchiseBillingTransition.loadConts_Now(this.franchiseid, this.selectedTab, this.selectedItem, this.continfo);

        }

    }