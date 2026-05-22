public class TestContractController {
  @AuraEnabled(cacheable=true)
    public static List<ContractWrapper> getContractsWithConsents() {
        List<ContractWrapper> demo = new List<ContractWrapper>();

        demo.add(new ContractWrapper(
            '8001A000000Xyz1', 'Contract A', 'Acme Inc', Date.newInstance(2025, 8, 1),
            new List<ConsentGroup>{
                new ConsentGroup('One-Time', new List<Consent>{
                    new Consent('a01ABC000001', 'PC-12345'),
                    new Consent('a01ABC000002', 'PC-67890')
                }),
                new ConsentGroup('Fixed Recurring', new List<Consent>{
                    new Consent('a01ABC000003', 'PC-54321')
                })
            }
        ));

        demo.add(new ContractWrapper(
            '8001A000000Xyz2', 'Contract B', 'Beta LLC', Date.newInstance(2025, 9, 15),
            new List<ConsentGroup>{
                new ConsentGroup('One Time + Fixed Recurring', new List<Consent>{
                    new Consent('a01ABC000004', 'PC-99999')
                })
            }
        ));

        demo.add(new ContractWrapper(
    '8001A000000Xyz3', 'Contract C', 'Gamma Corp', Date.newInstance(2025, 10, 5),
    new List<ConsentGroup>{
        new ConsentGroup('One-Time', new List<Consent>{
            new Consent('a01ABC000001', 'PC-10001'),
            new Consent('a01ABC000002', 'PC-10002'),
            new Consent('a01ABC000003', 'PC-10003'),
            new Consent('a01ABC000004', 'PC-10004'),
            new Consent('a01ABC000005', 'PC-10005'),
            new Consent('a01ABC000006', 'PC-10006'),
            new Consent('a01ABC000007', 'PC-10007'),
            new Consent('a01ABC000008', 'PC-10008'),
            new Consent('a01ABC000009', 'PC-10009'),
            new Consent('a01ABC000010', 'PC-10010')
        })
    }
));

        return demo;
    }

    public class ContractWrapper {
        @AuraEnabled public String Id;
        @AuraEnabled public String Name;
        @AuraEnabled public String AccountName;
        @AuraEnabled public Date StartDate;
        @AuraEnabled public List<ConsentGroup> paymentConsentGroups;

        public ContractWrapper(String id, String name, String accName, Date start, List<ConsentGroup> groups) {
            this.Id = id;
            this.Name = name;
            this.AccountName = accName;
            this.StartDate = start;
            this.paymentConsentGroups = groups;
        }
    }

    public class ConsentGroup {
        @AuraEnabled public String type;
        @AuraEnabled public List<Consent> consents;

        public ConsentGroup(String type, List<Consent> consents) {
            this.type = type;
            this.consents = consents;
        }
    }

    public class Consent {
        @AuraEnabled public String Id;
        @AuraEnabled public String Name;

        public Consent(String id, String name) {
            this.Id = id;
            this.Name = name;
        }
    }
}