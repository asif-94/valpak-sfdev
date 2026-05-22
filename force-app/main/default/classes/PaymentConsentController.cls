public without sharing class PaymentConsentController {

    @AuraEnabled(cacheable=true)
    public static ConsentData getConsentData(String reqRaw) {
        try {
            String reqClean = normalizeReq(reqRaw);
            String reqEncoded = reEncode(reqClean); 

            List<ChargentOrders__Payment_Request__c> prList = [  
                SELECT Id, Name,
                    ZVP_Payment_Recurrence__c,
                    ZVP_Recurring_Type__c,
                    ZVP_Frequency__c,
                    ZVP_One_Time_Charge_Amount__c, 
                    ZVP_Recurring_Charge_Amount__c,
                    ZVP_Number_of_Payments__c,
                    ZVP_Preferred_Billing_Date__c,
                    ZVP_Preferred_Billing_Day__c,
                    ZVP_One_Time_Requested_Date__c,
                    ZVP_Requested_Recurrence_Summary__c,
                    ZVP_Contract__c,
                    ZVP_Contract_End_Date__c,
                    ZVP_Link_Expiration_Date__c,
                    ChargentOrders__Status__c,
                    Account__c,
                    Account__r.Id,
                    Account__r.Name,
                    Account__r.ZVP_Franchise__c,
                    Account__r.ZVP_Franchise__r.Name,
                    Account__r.ZVP_Franchise__r.ZVP_Account_Control__c,
                    Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Template__c,
                    Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c
                FROM ChargentOrders__Payment_Request__c
                WHERE ZVP_req__c = :reqClean OR ZVP_req__c = :reqEncoded
                LIMIT 1
            ];

            if (prList.isEmpty()) {
                throw new AuraHandledException('Payment request not found or link expired.');
            }
            ChargentOrders__Payment_Request__c pr = prList[0];

            if (pr.ChargentOrders__Status__c == 'Paid'
                || pr.ChargentOrders__Status__c == 'Canceled'
                || (pr.ZVP_Link_Expiration_Date__c != null && pr.ZVP_Link_Expiration_Date__c < System.now())) {
                throw new AuraHandledException('This payment consent link is no longer valid.');
            }

            ConsentData data = new ConsentData();
            data.paymentRequestId = pr.Id;
            data.paymentRequestName = pr.Name;
            data.accountId = pr.Account__c;
            data.accountName = pr.Account__r != null ? pr.Account__r.Name : null;
            data.recurrenceSummary = pr.ZVP_Requested_Recurrence_Summary__c;

            // Contract info
            if (pr.ZVP_Contract__c != null) {
                List<Contract> contracts = [
                    SELECT Id, ContractNumber, StartDate, EndDate, ZVP_Contract_Amount__c
                    FROM Contract
                    WHERE Id = :pr.ZVP_Contract__c
                    LIMIT 1
                ];
                if (!contracts.isEmpty()) {
                    Contract c = contracts[0];
                    data.contractId = c.Id;
                    data.contractNumber = c.ContractNumber;
                    data.contractStartDate = c.StartDate;
                    data.contractEndDate = c.EndDate;
                    data.contractTotalAmount = c.ZVP_Contract_Amount__c;
                    data.contractPeriod = formatContractPeriod(c.StartDate, c.EndDate);
                }
            }

            data.chargeSchedule = calculateScheduleForRequest(pr);
            data.savedPaymentMethods = getSavedPaymentMethods(pr.Account__c);
            data.availableGatewayTypes = getGatewayTypes(pr.Account__r != null ? pr.Account__r.ZVP_Franchise__c : null);
            data.termsText = buildTermsText(pr);

            if (pr.Account__r != null
                && pr.Account__r.ZVP_Franchise__r != null
                && pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r != null
                && pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c != null) {
                data.franchiseLogoUrl = System.URL.getOrgDomainURL().toExternalForm()
                    + '/servlet/servlet.FileDownload?file='
                    + pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c;
                data.franchiseName = pr.Account__r.ZVP_Franchise__r.Name;
            }

            return data;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading consent data: ' + e.getMessage());
        }
    }

    // -----------------------------------------------------------------------
    // Submit consent (mirrors ConsentFormController.getStep4 for the
    // existing-payment-method path; new-method path returns needsCapture so
    // callers can route to a tokenization step)
    // -----------------------------------------------------------------------
    @AuraEnabled
    public static SubmitResult submitConsent(SubmitInput input) {
        try {
            if (input == null) {
                throw new AuraHandledException('Missing submission input.');
            }
            if (input.agreedToTerms != true) {
                throw new AuraHandledException('You must agree to the Terms of Use to submit.');
            }
            if (String.isBlank(input.transactionEmail) || String.isBlank(input.billingEmail) || String.isBlank(input.formCompletedBy)) {
                throw new AuraHandledException('Please complete all required fields.');
            }
            if (input.transactionEmail.toLowerCase().contains('valpak')
                || input.billingEmail.toLowerCase().contains('valpak')) {
                throw new AuraHandledException('Emails cannot contain "valpak".');
            }

            String reqClean = normalizeReq(input.reqRaw);
            String reqEncoded = reEncode(reqClean);

            List<ChargentOrders__Payment_Request__c> prList = [
                SELECT Id, Name,
                    ChargentOrders__Status__c,
                    ZVP_Contract__c,
                    ZVP_Contract_End_Date__c,
                    ZVP_Link_Expiration_Date__c,
                    ZVP_Combine_Same_Month_Contract_Charges__c,
                    ZVP_Payment_Recurrence__c,
                    ZVP_Frequency__c,
                    Account__c,
                    Account__r.Id,
                    Account__r.Name,
                    Account__r.ZVP_Franchise__c,
                    Account__r.ZVP_Franchise__r.ZVP_Account_Control__c,
                    Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Template__c
                FROM ChargentOrders__Payment_Request__c
                WHERE ZVP_req__c = :reqClean OR ZVP_req__c = :reqEncoded
                LIMIT 1
            ];
            if (prList.isEmpty()) {
                throw new AuraHandledException('Payment request not found.');
            }
            ChargentOrders__Payment_Request__c pr = prList[0];
            if (pr.ChargentOrders__Status__c == 'Paid'
                || pr.ChargentOrders__Status__c == 'Canceled'
                || (pr.ZVP_Link_Expiration_Date__c != null && pr.ZVP_Link_Expiration_Date__c < System.now())) {
                throw new AuraHandledException('This payment consent link is no longer valid.');
            }

            String paymentOption = input.paymentOption;
            if (paymentOption == 'cc' || paymentOption == 'ach') {
                SubmitResult res = new SubmitResult();
                res.status = 'needsCapture';
                res.gatewayType = (paymentOption == 'ach') ? 'Bank Account' : 'Credit Card';
                res.message = 'Capture of new payment methods is not yet wired up in this flow.';
                return res;
            }

            if (paymentOption != 'existing') {
                throw new AuraHandledException('Unsupported payment option.');
            }
            if (String.isBlank(input.selectedSavedMethodId)) {
                throw new AuraHandledException('Please select a saved payment method.');
            }

            List<ChargentOrders__ChargentOrder__c> orderList = [
                SELECT Id,
                    ZVP_Payment_Method_Nickname__c,
                    ZVP_Payment_Method_Details__c,
                    ChargentOrders__Payment_Method__c
                FROM ChargentOrders__ChargentOrder__c
                WHERE Id = :input.selectedSavedMethodId
                    AND ChargentOrders__Account__c = :pr.Account__c
                    AND ZVP_Active_Gateway__c = TRUE
                    AND ZVP_Active_Payment_Method__c = TRUE
                    AND ChargentOrders__Tokenization__c <> ''
                LIMIT 1
            ];
            if (orderList.isEmpty()) {
                throw new AuraHandledException('Selected payment method is no longer available.');
            }
            ChargentOrders__ChargentOrder__c chargentOrder = orderList[0];

            String gatewayType = (chargentOrder.ChargentOrders__Payment_Method__c == 'Credit Card')
                ? 'Credit Card' : 'Bank Account';

            Date effectiveEndDate = pr.ZVP_Contract_End_Date__c != null
                ? pr.ZVP_Contract_End_Date__c
                : Date.today().addYears(1);
            if (effectiveEndDate < Date.today()) {
                effectiveEndDate = Date.today().addYears(1);
            }

            String termsText = buildTermsText(pr);
            String termsTextNoBreaks = termsText != null ? termsText.replace('<br/>', '') : '';

            ZVP_Payment_Consent__c consent = new ZVP_Payment_Consent__c();
            consent.ZVP_Payment_Request__c = pr.Id;
            consent.ZVP_Contract__c = pr.ZVP_Contract__c;
            consent.ZVP_Combine_Same_Month_Contract_Charges__c = pr.ZVP_Combine_Same_Month_Contract_Charges__c;
            consent.ZVP_Effective_Start_Date__c = Date.today();
            consent.ZVP_Effective_End_Date__c = effectiveEndDate;
            consent.ZVP_Submit_Date__c = System.now();
            consent.ZVP_Consent_Status__c = 'Created';
            consent.ZVP_Original_Chargent_Order_Id__c = chargentOrder.Id;
            consent.ZVP_Gateway_Type__c = gatewayType;
            consent.ZVP_Payment_Method_Details__c = chargentOrder.ZVP_Payment_Method_Details__c;
            consent.ZVP_Payment_Method_Nickname__c = chargentOrder.ZVP_Payment_Method_Nickname__c;
            consent.ZVP_Transaction_Receipt_Email__c = input.transactionEmail;
            consent.ZVP_Billing_Documentation_Email__c = input.billingEmail;
            consent.ZVP_Submit_Name__c = input.formCompletedBy;
            consent.ZVP_Read_and_Agree_to_Terms_of_Use__c = true;
            consent.ZVP_Terms_of_Use__c = termsTextNoBreaks;
            if (input.latitude != null) consent.ZVP_Geolocation__Latitude__s = input.latitude;
            if (input.longitude != null) consent.ZVP_Geolocation__Longitude__s = input.longitude;
            if (String.isNotBlank(input.ipAddress)) consent.ZVP_IP_Address__c = input.ipAddress;

            insert consent;

            pr.ChargentOrders__Status__c = 'Paid';
            update pr;

            SubmitResult res = new SubmitResult();
            res.status = 'success';
            res.consentId = consent.Id;
            return res;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error submitting consent: ' + e.getMessage());
        }
    }

    public class SubmitInput {
        @AuraEnabled public String reqRaw;
        @AuraEnabled public String paymentOption;
        @AuraEnabled public String selectedSavedMethodId;
        @AuraEnabled public String transactionEmail;
        @AuraEnabled public String billingEmail;
        @AuraEnabled public String formCompletedBy;
        @AuraEnabled public Boolean agreedToTerms;
        @AuraEnabled public Decimal latitude;
        @AuraEnabled public Decimal longitude;
        @AuraEnabled public String ipAddress;
    }

    public class SubmitResult {
        @AuraEnabled public String status;
        @AuraEnabled public String consentId;
        @AuraEnabled public String gatewayType;
        @AuraEnabled public String message;
    }

    // -----------------------------------------------------------------------
    // Req-parameter handling (mirrors ConsentFormController behavior)
    // -----------------------------------------------------------------------
    private static String normalizeReq(String raw) {
        if (String.isBlank(raw)) {
            return raw;
        }
        // LWC already decodes via URLSearchParams; raw should be the decoded form.
        return raw;
    }

    private static String reEncode(String reqClean) {
        if (String.isBlank(reqClean)) {
            return reqClean;
        }
        String encoded = EncodingUtil.urlEncode(reqClean, 'UTF-8');
        encoded = encoded.replace('/', '%2F');
        encoded = encoded.replace('+', '%2B');
        encoded = encoded.replace('=', '%3D');
        return encoded;
    }

    // -----------------------------------------------------------------------
    // Charge schedule (logic mirrored from PaymentRequestEditorController so
    // it can run without sharing for guest users)
    // -----------------------------------------------------------------------
    private static List<ChargeScheduleItem> calculateScheduleForRequest(ChargentOrders__Payment_Request__c pr) {
        String chargeType = pr.ZVP_Payment_Recurrence__c;
        if (String.isBlank(chargeType)) {
            return new List<ChargeScheduleItem>();
        }

        String recurringType = pr.ZVP_Recurring_Type__c;
        String frequency = pr.ZVP_Frequency__c;
        Decimal oneTimeAmount = pr.ZVP_One_Time_Charge_Amount__c;
        Decimal recurringAmount = pr.ZVP_Recurring_Charge_Amount__c;
        Integer numberOfCharges = pr.ZVP_Number_of_Payments__c != null
            ? Integer.valueOf(pr.ZVP_Number_of_Payments__c) : 0;
        String preferredDayOfMonth = pr.ZVP_Preferred_Billing_Date__c;
        String preferredDayOfWeek = pr.ZVP_Preferred_Billing_Day__c;
        Date oneTimeDate = pr.ZVP_One_Time_Requested_Date__c;
        Date startDate = Date.today();

        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();

        if (chargeType.contains('One Time')) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.id = 'one-time';
            item.chargeDate = (oneTimeDate != null && oneTimeDate > Date.today()) ? oneTimeDate : Date.today();
            item.amount = oneTimeAmount != null ? oneTimeAmount : 0;
            item.description = 'One Time Charge';
            schedule.add(item);
        }

        if (chargeType.contains('Recurring')) {
            if (recurringType != null && recurringType.contains('Flat Amount')) {
                schedule.addAll(calculateFlatRecurringSchedule(
                    recurringAmount, numberOfCharges, frequency, startDate, preferredDayOfWeek, preferredDayOfMonth));
            } else if (recurringType == 'Variable Amount - Monthly') {
                schedule.addAll(calculateVariableMonthlySchedule(pr.ZVP_Contract__c, preferredDayOfMonth));
            } else if (recurringType == 'Variable Amount - Order Based') {
                schedule.addAll(calculateVariableOrderBasedSchedule(pr.ZVP_Contract__c));
            } else {
                schedule.addAll(calculateRecurringSchedule(recurringAmount, startDate, frequency));
            }
        }

        Integer idx = 0;
        for (ChargeScheduleItem item : schedule) {
            if (String.isBlank(item.id)) {
                item.id = 'sched-' + idx;
            }
            idx++;
        }
        return schedule;
    }

    private static List<ChargeScheduleItem> calculateRecurringSchedule(Decimal totalAmount, Date startDate, String frequency) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        if (totalAmount == null) totalAmount = 0;

        if (frequency == 'Order Based') {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = startDate;
            item.amount = totalAmount;
            item.description = 'Order-Based Charge';
            schedule.add(item);
        } else if (frequency == 'Weekly') {
            Integer weeks = 4;
            Decimal perPeriod = totalAmount / weeks;
            Date cursor = startDate;
            for (Integer i = 0; i < weeks; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = cursor;
                item.amount = perPeriod;
                item.description = 'Weekly Charge ' + (i + 1) + ' of ' + weeks;
                schedule.add(item);
                cursor = cursor.addDays(7);
            }
        } else if (frequency == 'BiWeekly') {
            Integer periods = 2;
            Decimal perPeriod = totalAmount / periods;
            Date cursor = startDate;
            for (Integer i = 0; i < periods; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = cursor;
                item.amount = perPeriod;
                item.description = 'Bi-Weekly Charge ' + (i + 1) + ' of ' + periods;
                schedule.add(item);
                cursor = cursor.addDays(14);
            }
        } else if (frequency == 'Monthly') {
            Integer months = 3;
            Decimal perPeriod = totalAmount / months;
            Date cursor = startDate;
            for (Integer i = 0; i < months; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = cursor;
                item.amount = perPeriod;
                item.description = 'Monthly Charge ' + (i + 1) + ' of ' + months;
                schedule.add(item);
                cursor = cursor.addMonths(1);
            }
        } else if (frequency == 'Flat Recurring') {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = startDate;
            item.amount = totalAmount;
            item.description = 'Flat Recurring Charge';
            schedule.add(item);
        }
        return schedule;
    }

    private static List<ChargeScheduleItem> calculateFlatRecurringSchedule(
        Decimal flatAmount, Integer flatNumberOfCharges, String flatFrequency,
        Date startDate, String preferredDayOfWeek, String preferredDayOfMonth) {

        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        if (flatAmount == null) flatAmount = 0;
        if (flatNumberOfCharges == null || flatNumberOfCharges <= 0) return schedule;

        Date currentDate = calculateNextBillingDate(startDate, flatFrequency, preferredDayOfWeek, preferredDayOfMonth);

        for (Integer i = 0; i < flatNumberOfCharges; i++) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = currentDate;
            item.amount = flatAmount;
            item.description = 'Charge ' + (i + 1) + ' of ' + flatNumberOfCharges
                + (String.isBlank(flatFrequency) ? '' : ' (' + flatFrequency.toLowerCase() + ')');
            schedule.add(item);

            if (flatFrequency == 'Weekly') {
                currentDate = currentDate.addDays(7);
                currentDate = adjustToDayOfWeek(currentDate, preferredDayOfWeek);
            } else if (flatFrequency == 'BiWeekly') {
                currentDate = currentDate.addDays(14);
                currentDate = adjustToDayOfWeek(currentDate, preferredDayOfWeek);
            } else if (flatFrequency == 'Monthly') {
                currentDate = currentDate.addMonths(1);
                if (String.isNotBlank(preferredDayOfMonth)) {
                    Integer pd = Integer.valueOf(preferredDayOfMonth);
                    Integer dim = Date.daysInMonth(currentDate.year(), currentDate.month());
                    currentDate = Date.newInstance(currentDate.year(), currentDate.month(), Math.min(pd, dim));
                }
            }
        }
        return schedule;
    }

    private static Date adjustToDayOfWeek(Date d, String preferredDayOfWeek) {
        if (String.isBlank(preferredDayOfWeek)) return d;
        Integer target = getDayOfWeekNumber(preferredDayOfWeek);
        if (target == null) return d;
        Integer currentDow = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(d), 7);
        if (currentDow == target) return d;
        Integer diff = Math.mod(target - currentDow + 7, 7);
        return d.addDays(diff);
    }

    private static Date calculateNextBillingDate(Date startDate, String frequency, String preferredDayOfWeek, String preferredDayOfMonth) {
        Date effective = startDate;
        if (effective <= Date.today()) effective = Date.today().addDays(1);
        Date nextDate = effective;
        Date tomorrow = Date.today().addDays(1);

        if (frequency == 'Weekly' || frequency == 'BiWeekly') {
            if (String.isNotBlank(preferredDayOfWeek)) {
                Integer target = getDayOfWeekNumber(preferredDayOfWeek);
                Date search = tomorrow;
                for (Integer i = 0; i < 7; i++) {
                    Integer dow = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(search.addDays(i)), 7);
                    if (dow == target) { nextDate = search.addDays(i); break; }
                }
            } else {
                nextDate = tomorrow;
            }
        } else if (frequency == 'Monthly') {
            if (String.isNotBlank(preferredDayOfMonth)) {
                Integer pd = Integer.valueOf(preferredDayOfMonth);
                Integer curDay = effective.day(), curMonth = effective.month(), curYear = effective.year();
                if (curDay < pd) {
                    Integer dim = Date.daysInMonth(curYear, curMonth);
                    nextDate = Date.newInstance(curYear, curMonth, Math.min(pd, dim));
                } else {
                    Integer nm = curMonth == 12 ? 1 : curMonth + 1;
                    Integer ny = curMonth == 12 ? curYear + 1 : curYear;
                    Integer dim = Date.daysInMonth(ny, nm);
                    nextDate = Date.newInstance(ny, nm, Math.min(pd, dim));
                }
                if (nextDate <= Date.today()) {
                    nextDate = nextDate.addMonths(1);
                    Integer dim = Date.daysInMonth(nextDate.year(), nextDate.month());
                    nextDate = Date.newInstance(nextDate.year(), nextDate.month(), Math.min(pd, dim));
                }
            } else {
                nextDate = tomorrow.addMonths(1);
            }
        }
        return nextDate;
    }

    private static Integer getDayOfWeekNumber(String dayOfWeek) {
        Map<String, Integer> m = new Map<String, Integer>{
            'Monday' => 0, 'Tuesday' => 1, 'Wednesday' => 2, 'Thursday' => 3,
            'Friday' => 4, 'Saturday' => 5, 'Sunday' => 6
        };
        return m.get(dayOfWeek);
    }

    private static List<ChargeScheduleItem> calculateVariableMonthlySchedule(Id contractId, String preferredDayOfMonth) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        if (contractId == null || String.isBlank(preferredDayOfMonth)) return schedule;

        Integer preferredDay = Integer.valueOf(preferredDayOfMonth);
        List<Contract> contracts = [SELECT Id, EndDate FROM Contract WHERE Id = :contractId LIMIT 1];
        if (contracts.isEmpty() || contracts[0].EndDate == null) return schedule;
        Date contractEndDate = contracts[0].EndDate;

        List<ZVP_Order_Product_Summary__c> opsList = [
            SELECT Id, ZVP_Start_Date__c, ZVP_Total_Price__c,
                ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c,
                ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Contract__c = :contractId
                AND ZVP_Quantity__c > 0
                AND ZVP_Origin_Order_Product__r.ZVP_Discount_Promotion__c <> 'CCO'
                AND ZVP_Start_Date__c > TODAY
            ORDER BY ZVP_Start_Date__c ASC
        ];

        Map<String, BundleInfo> bundles = new Map<String, BundleInfo>();
        for (ZVP_Order_Product_Summary__c ops : opsList) {
            String bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) bundleId = 'UNB-' + ops.Id;
            BundleInfo b = bundles.get(bundleId);
            if (b == null) {
                b = new BundleInfo();
                b.earliestStartDate = ops.ZVP_Start_Date__c;
                b.totalAmount = 0;
                bundles.put(bundleId, b);
            }
            if (ops.ZVP_Start_Date__c != null && ops.ZVP_Start_Date__c < b.earliestStartDate) {
                b.earliestStartDate = ops.ZVP_Start_Date__c;
            }
            if (ops.ZVP_Total_Price__c != null) b.totalAmount += ops.ZVP_Total_Price__c;
        }

        List<Date> chargeDates = new List<Date>();
        Date today = Date.today();
        Integer dim = Date.daysInMonth(today.year(), today.month());
        Date first = Date.newInstance(today.year(), today.month(), Math.min(preferredDay, dim));
        if (first <= today) {
            Integer nm = today.month() == 12 ? 1 : today.month() + 1;
            Integer ny = today.month() == 12 ? today.year() + 1 : today.year();
            Integer dimNext = Date.daysInMonth(ny, nm);
            first = Date.newInstance(ny, nm, Math.min(preferredDay, dimNext));
        }
        Date cursor = first;
        while (cursor <= contractEndDate) {
            chargeDates.add(cursor);
            Integer nm = cursor.month() == 12 ? 1 : cursor.month() + 1;
            Integer ny = cursor.month() == 12 ? cursor.year() + 1 : cursor.year();
            Integer d = Date.daysInMonth(ny, nm);
            cursor = Date.newInstance(ny, nm, Math.min(preferredDay, d));
        }
        if (chargeDates.isEmpty()) return schedule;

        Map<Date, Decimal> totalsByDate = new Map<Date, Decimal>();
        for (Date d : chargeDates) totalsByDate.put(d, 0);

        for (BundleInfo b : bundles.values()) {
            if (b.earliestStartDate == null || b.totalAmount == null || b.totalAmount == 0) continue;
            Date chargeBefore, chargeAfter;
            for (Date d : chargeDates) {
                if (d <= b.earliestStartDate) chargeBefore = d;
                else { chargeAfter = d; break; }
            }
            Date assigned;
            if (chargeBefore != null) {
                Integer diff = chargeBefore.daysBetween(b.earliestStartDate);
                assigned = (diff <= 20) ? chargeBefore : (chargeAfter != null ? chargeAfter : chargeBefore);
            } else {
                assigned = chargeAfter;
            }
            if (assigned != null) totalsByDate.put(assigned, totalsByDate.get(assigned) + b.totalAmount);
        }

        List<Date> nonZero = new List<Date>();
        for (Date d : chargeDates) {
            Decimal amt = totalsByDate.get(d);
            if (amt != null && amt > 0) nonZero.add(d);
        }
        Integer idx = 1, total = nonZero.size();
        for (Date d : nonZero) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = d;
            item.amount = totalsByDate.get(d);
            item.description = 'Monthly Charge ' + idx + ' of ' + total;
            schedule.add(item);
            idx++;
        }
        return schedule;
    }

    private static List<ChargeScheduleItem> calculateVariableOrderBasedSchedule(Id contractId) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        if (contractId == null) return schedule;

        List<ZVP_Order_Product_Summary__c> opsList = [
            SELECT Id, ZVP_Start_Date__c, ZVP_Total_Price__c,
                ZVP_Origin_Order_Product__r.Product2.ZVP_Charge_Offset_Number_Days__c,
                ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c,
                ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Contract__c = :contractId
                AND ZVP_Quantity__c > 0
                AND ZVP_Origin_Order_Product__r.ZVP_Discount_Promotion__c <> 'CCO'
                AND ZVP_Start_Date__c > TODAY
            ORDER BY ZVP_Start_Date__c ASC
        ];

        Map<String, BundleInfo> bundles = new Map<String, BundleInfo>();
        for (ZVP_Order_Product_Summary__c ops : opsList) {
            if (ops.ZVP_Start_Date__c == null) continue;
            String bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) bundleId = 'UNB-' + ops.Id;
            Decimal offsetDec = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Charge_Offset_Number_Days__c;
            Integer offsetDays = offsetDec != null ? Integer.valueOf(offsetDec) : 0;
            Date lineDate = ops.ZVP_Start_Date__c.addDays(offsetDays);

            BundleInfo b = bundles.get(bundleId);
            if (b == null) {
                b = new BundleInfo();
                b.earliestStartDate = lineDate;
                b.totalAmount = 0;
                bundles.put(bundleId, b);
            } else if (lineDate < b.earliestStartDate) {
                b.earliestStartDate = lineDate;
            }
            if (ops.ZVP_Total_Price__c != null) b.totalAmount += ops.ZVP_Total_Price__c;
        }

        Map<Date, Decimal> totalsByDate = new Map<Date, Decimal>();
        for (BundleInfo b : bundles.values()) {
            if (b.earliestStartDate == null || b.totalAmount == null || b.totalAmount == 0) continue;
            Decimal existing = totalsByDate.get(b.earliestStartDate);
            totalsByDate.put(b.earliestStartDate, (existing == null ? 0 : existing) + b.totalAmount);
        }

        List<Date> sortedDates = new List<Date>(totalsByDate.keySet());
        sortedDates.sort();
        Integer idx = 1, total = sortedDates.size();
        for (Date d : sortedDates) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = d;
            item.amount = totalsByDate.get(d);
            item.description = 'Order-Based Charge ' + idx + ' of ' + total;
            schedule.add(item);
            idx++;
        }
        return schedule;
    }

    // -----------------------------------------------------------------------
    // Saved payment methods (logic mirrored from ConsentFormController)
    // -----------------------------------------------------------------------
    private static List<SavedPaymentMethod> getSavedPaymentMethods(Id accountId) {
        List<SavedPaymentMethod> results = new List<SavedPaymentMethod>();
        if (accountId == null) return results;

        for (ChargentOrders__ChargentOrder__c co : [
            SELECT Id, ZVP_Payment_Method_Nickname__c, ZVP_Payment_Method_Details__c,
                ChargentOrders__Payment_Method__c
            FROM ChargentOrders__ChargentOrder__c
            WHERE ChargentOrders__Account__c = :accountId
                AND ZVP_Active_Gateway__c = TRUE
                AND ZVP_Active_Payment_Method__c = TRUE
                AND ChargentOrders__Tokenization__c <> ''
        ]) {
            SavedPaymentMethod m = new SavedPaymentMethod();
            m.id = co.Id;
            m.nickname = co.ZVP_Payment_Method_Nickname__c;
            m.details = co.ZVP_Payment_Method_Details__c;
            m.paymentMethodType = co.ChargentOrders__Payment_Method__c;
            m.label = String.isNotBlank(co.ZVP_Payment_Method_Nickname__c)
                ? co.ZVP_Payment_Method_Nickname__c + ': ' + co.ZVP_Payment_Method_Details__c
                : co.ZVP_Payment_Method_Details__c;
            results.add(m);
        }
        return results;
    }

    private static List<GatewayOption> getGatewayTypes(Id franchiseId) {
        List<GatewayOption> options = new List<GatewayOption>();
        if (franchiseId == null) return options;

        Boolean hasCC = false, hasACH = false;
        for (ChargentBase__Gateway__c g : [
            SELECT Id, ACH__c, Credit_Card__c
            FROM ChargentBase__Gateway__c
            WHERE ChargentBase__Active__c = TRUE AND ZVP_Franchise__c = :franchiseId
        ]) {
            if (g.Credit_Card__c) hasCC = true;
            if (g.ACH__c) hasACH = true;
        }
        if (hasCC) {
            GatewayOption o = new GatewayOption();
            o.value = 'Credit Card';
            o.label = 'Credit Card';
            options.add(o);
        }
        if (hasACH) {
            GatewayOption o = new GatewayOption();
            o.value = 'Bank Account';
            o.label = 'Bank Account';
            options.add(o);
        }
        return options;
    }

    // -----------------------------------------------------------------------
    // Terms of use (logic mirrored from ConsentFormController.getCustMeta + getTermsText)
    // -----------------------------------------------------------------------
    private static String buildTermsText(ChargentOrders__Payment_Request__c pr) {
        if (pr.Account__r == null
            || pr.Account__r.ZVP_Franchise__r == null
            || pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r == null
            || String.isBlank(pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Template__c)) {
            return '';
        }
        String templateApiName = pr.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Template__c;

        List<ZVP_Payment_Consent_Template__mdt> tmpls = [
            SELECT
                ZVP_Fixed_Recurring_Monthly_Dynamic_Term__c,
                ZVP_Fixed_Recurring_Other_Dynamic_Terms__c,
                ZVP_Fixed_Recurring_Weekly_Dynamic_Terms__c,
                ZVP_One_Time_Dynamic_Terms__c,
                ZVP_Terms_of_Use_Section_1__c,
                ZVP_Terms_of_Use_Section_2__c,
                ZVP_Variable_Recurring_Dynamic_Terms__c,
                ZVP_Flat_Amount_Recurring_Dynamic_Terms__c
            FROM ZVP_Payment_Consent_Template__mdt
            WHERE QualifiedApiName = :templateApiName
            LIMIT 1
        ];
        if (tmpls.isEmpty()) return '';
        ZVP_Payment_Consent_Template__mdt t = tmpls[0];

        String dyn = '';
        String recurrence = pr.ZVP_Payment_Recurrence__c;
        String freq = pr.ZVP_Frequency__c;

        if (recurrence == 'One Time') {
            dyn = t.ZVP_One_Time_Dynamic_Terms__c;
        } else if (recurrence == 'Fixed Recurring' && freq == 'Weekly') {
            dyn = t.ZVP_Fixed_Recurring_Weekly_Dynamic_Terms__c;
        } else if (recurrence == 'Fixed Recurring' && freq == 'Monthly') {
            dyn = t.ZVP_Fixed_Recurring_Monthly_Dynamic_Term__c;
        } else if (recurrence == 'One Time + Fixed Recurring' && freq == 'Weekly') {
            dyn = String.valueOf(t.ZVP_One_Time_Dynamic_Terms__c) + ' ' + String.valueOf(t.ZVP_Fixed_Recurring_Weekly_Dynamic_Terms__c);
        } else if (recurrence == 'One Time + Fixed Recurring' && freq == 'Monthly') {
            dyn = String.valueOf(t.ZVP_One_Time_Dynamic_Terms__c) + ' ' + String.valueOf(t.ZVP_Fixed_Recurring_Monthly_Dynamic_Term__c);
        } else if (recurrence == 'Flat Amount Recurring') {
            dyn = t.ZVP_Flat_Amount_Recurring_Dynamic_Terms__c;
        } else if (recurrence == 'Variable Recurring') {
            dyn = t.ZVP_Variable_Recurring_Dynamic_Terms__c;
        }

        String section1 = t.ZVP_Terms_of_Use_Section_1__c != null ? t.ZVP_Terms_of_Use_Section_1__c : '';
        String section2 = t.ZVP_Terms_of_Use_Section_2__c != null ? t.ZVP_Terms_of_Use_Section_2__c : '';
        if (dyn == null) dyn = '';
        return section1 + dyn + section2;
    }

    // -----------------------------------------------------------------------
    // Helpers
    // -----------------------------------------------------------------------
    private static String formatContractPeriod(Date startDate, Date endDate) {
        if (startDate == null && endDate == null) return '';
        String s = startDate != null ? startDate.format() : '';
        String e = endDate != null ? endDate.format() : '';
        return s + ' - ' + e;
    }

    // -----------------------------------------------------------------------
    // Wrappers
    // -----------------------------------------------------------------------
    public class ConsentData {
        @AuraEnabled public String paymentRequestId;
        @AuraEnabled public String paymentRequestName;
        @AuraEnabled public String accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public String contractId;
        @AuraEnabled public String contractNumber;
        @AuraEnabled public Decimal contractTotalAmount;
        @AuraEnabled public Date contractStartDate;
        @AuraEnabled public Date contractEndDate;
        @AuraEnabled public String contractPeriod;
        @AuraEnabled public String recurrenceSummary;
        @AuraEnabled public List<ChargeScheduleItem> chargeSchedule;
        @AuraEnabled public List<SavedPaymentMethod> savedPaymentMethods;
        @AuraEnabled public List<GatewayOption> availableGatewayTypes;
        @AuraEnabled public String termsText;
        @AuraEnabled public String franchiseLogoUrl;
        @AuraEnabled public String franchiseName;
    }

    public class ChargeScheduleItem {
        @AuraEnabled public String id;
        @AuraEnabled public Date chargeDate;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public String description;
    }

    public class SavedPaymentMethod {
        @AuraEnabled public String id;
        @AuraEnabled public String label;
        @AuraEnabled public String nickname;
        @AuraEnabled public String details;
        @AuraEnabled public String paymentMethodType;
    }

    public class GatewayOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
    }

    private class BundleInfo {
        public Date earliestStartDate;
        public Decimal totalAmount;
    }
}