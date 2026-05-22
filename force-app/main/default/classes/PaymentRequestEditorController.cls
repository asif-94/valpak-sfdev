public with sharing class PaymentRequestEditorController {
    
    @AuraEnabled(cacheable=true)
    public static PaymentRequestData getPaymentRequest(String recordId) {
        try {
            PaymentRequestData data = new PaymentRequestData(); 
            
            // Determine if recordId is Payment Request or Chargent Order
            String objectType = Id.valueOf(recordId).getSObjectType().getDescribe().getName();
            
            if (objectType == 'ChargentOrders__Payment_Request__c') {
                // Query Payment Request with related Contract and Account
                List<ChargentOrders__Payment_Request__c> prList = [
                    SELECT 
                        Id, Name,
                        ZVP_Contract__c,
                        ZVP_Contract__r.Id,
                        ZVP_Contract__r.ContractNumber,
                        ZVP_Contract__r.StartDate,
                        ZVP_Contract__r.EndDate,
                        ZVP_Contract__r.ZVP_Contract_Amount__c,
                        Account__c,
                        Account__r.Id,
                        Account__r.Name,
                        Account__r.BillingCity,
                        Account__r.BillingState,
                        Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Franchise_Payment_Request_Notes__c,
                        ZVP_One_Time_Charge_Amount__c,
                        ZVP_Recurring_Charge_Amount__c,
                        ChargentOrders__Notes__c,
                        ZVP_Franchise_Payment_Request_Notes__c,
                        ZVP_Request_Status__c,
                        ZVP_Request_Source__c,
                        ZVP_Recurring_Type__c,
                        ZVP_Frequency__c,
                        ZVP_Payment_Recurrence__c,
                        ZVP_Preferred_Billing_Date__c,
                        ZVP_Preferred_Billing_Day__c,
                        ZVP_One_Time_Requested_Date__c,
                        ZVP_Number_of_Payments__c,
                        ChargentOrders__Billing_Contact__c,
                        ChargentOrders__Email_Address__c,
                        ZVP_Internal_Notes__c
                    FROM ChargentOrders__Payment_Request__c
                    WHERE Id = :recordId 
                    LIMIT 1
                ];
                
                if (prList.isEmpty()) {
                    throw new AuraHandledException('Payment Request not found');
                }
                
                ChargentOrders__Payment_Request__c pr = prList[0];
                data.paymentRequest = pr;
                data.contractId = pr.ZVP_Contract__c;
                data.accountId = pr.Account__c;
                
                // Get franchise payment request notes
                String franchiseNotes = pr.Account__r?.ZVP_Franchise__r?.ZVP_Account_Control__r?.ZVP_Franchise_Payment_Request_Notes__c;
                data.franchisePaymentRequestNotes = franchiseNotes != null ? franchiseNotes : '';
                
                // Get Account Contacts
                if (pr.Account__c != null) {
                    data.contacts = [
                        SELECT Id, Name, Email, Title, Phone
                        FROM Contact
                        WHERE AccountId = :pr.Account__c AND Email != null
                        ORDER BY Name
                    ];
                }
            } else if (objectType == 'ChargentOrders__ChargentOrder__c') {
                // Query Chargent Order to get Account
                List<ChargentOrders__ChargentOrder__c> orderList = [
                    SELECT Id, ChargentOrders__Account__c, ChargentOrders__Account__r.Name
                    FROM ChargentOrders__ChargentOrder__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                
                if (orderList.isEmpty()) {
                    throw new AuraHandledException('Chargent Order not found');
                }
                
                ChargentOrders__ChargentOrder__c order = orderList[0];
                data.paymentRequest = null; // No existing payment request
                data.contractId = null;
                data.accountId = order.ChargentOrders__Account__c;
                
                // Get Account Contacts
                if (order.ChargentOrders__Account__c != null) {
                    data.contacts = [
                        SELECT Id, Name, Email, Title, Phone
                        FROM Contact
                        WHERE AccountId = :order.ChargentOrders__Account__c AND Email != null
                        ORDER BY Name
                    ];
                }
            } else {
                throw new AuraHandledException('Invalid record type. Expected Payment Request or Chargent Order.');
            }
            
            return data;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading payment request: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Contract> getContracts(String accountId) {
        try {
            return [
                SELECT Id, ContractNumber, ZVP_Contract_Details__c, StartDate, EndDate, ZVP_Contract_Amount__c, Status
                FROM Contract
                WHERE AccountId = :accountId 
                AND EndDate > TODAY 
                AND Status = 'Activated'
                ORDER BY ContractNumber
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error loading contracts: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<OrderProductSummaryWrapper> getOrderProductSummaries(String contractId) {
        try {
            List<OrderProductSummaryWrapper> results = new List<OrderProductSummaryWrapper>();
            
            // Query OrderProductSummary records linked to the contract
            // Note: OrderProductSummary is aggregated from Order/OrderItem
            List<ZVP_Order_Product_Summary__c> opsList = [
                SELECT 
                    Id, Name,
                    ZVP_Contract__c,
                    ZVP_Start_Date__c,
                    ZVP_End_Date__c,
                    ZVP_Total_Price__c,
                    ZVP_Quantity__c,
                    ZVP_Product_Code__c, 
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
            
            for (ZVP_Order_Product_Summary__c ops : opsList) {
                OrderProductSummaryWrapper wrapper = new OrderProductSummaryWrapper();
                wrapper.id = ops.Id;
                wrapper.name = ops.Name;
                wrapper.startDate = ops.ZVP_Start_Date__c;
                wrapper.endDate = ops.ZVP_End_Date__c;
                wrapper.totalPrice = ops.ZVP_Total_Price__c;
                wrapper.productCode = ops.ZVP_Product_Code__c;
                wrapper.offsetDays = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Charge_Offset_Number_Days__c != null ? Integer.valueOf(ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Charge_Offset_Number_Days__c) : 0;
                if(ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c != null){
                    wrapper.bundleGroupingId = ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c;
                } else if(ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c != null){
                    wrapper.bundleGroupingId = ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
                } else {
                    wrapper.bundleGroupingId = '';
                }
                results.add(wrapper);
            }
            
            return results;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading order summaries: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<ChargeScheduleItem> calculateChargeSchedule(
        String contractId,
        String chargeType,
        String recurringType,
        String frequency,
        Decimal totalAmount,
        Date startDate,
        Decimal flatAmount,
        Integer flatNumberOfCharges,
        String preferredBillingDayOfWeek,
        String preferredBillingDayOfMonth,
        Date oneTimePaymentDate
    ) {
        system.debug('Calculating charge schedule called');
        try {
            List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
            
            //create one time charge if needed
            if (chargeType.contains('One Time')) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                if(oneTimePaymentDate != null && oneTimePaymentDate > Date.today()){
                    item.chargeDate = oneTimePaymentDate;
                } else {
                    item.chargeDate = Date.today();
                }
                item.amount = totalAmount;
                item.description = 'One Time Charge';
                schedule.add(item);
            }

            // For recurring charges, determine schedule based on frequency and other parameters
            if (chargeType.contains('Recurring')) {
                if(recurringType != null && recurringType.contains('Flat Amount')) {
                    schedule.addAll(calculateFlatRecurringSchedule(flatAmount, flatNumberOfCharges, frequency, startDate, preferredBillingDayOfWeek, preferredBillingDayOfMonth));
                } else if (recurringType == 'Variable Amount - Monthly') {
                    schedule.addAll(calculateVariableMonthlySchedule(contractId, preferredBillingDayOfMonth));
                } else if (recurringType == 'Variable Amount - Order Based') {
                    schedule.addAll(calculateVariableOrderBasedSchedule(contractId));
                } else {
                    schedule.addAll(calculateRecurringSchedule(totalAmount, startDate, frequency));
                }
            }
            
            return schedule;
        } catch (Exception e) {
            throw new AuraHandledException('Error calculating schedule: ' + e.getMessage());
        }
    }
    
    private static List<ChargeScheduleItem> calculateRecurringSchedule(
        Decimal totalAmount,
        Date startDate,
        String frequency
    ) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        
        if (frequency == 'Order Based') {
            // Order Based: single charge on start date
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = startDate;
            item.amount = totalAmount;
            item.description = 'Order-Based Charge';
            schedule.add(item);
        }
        else if (frequency == 'Weekly') {
            Integer weeks = 4; // Default 4 weeks
            Decimal amountPerWeek = totalAmount / weeks;
            Date currentDate = startDate;
            
            for (Integer i = 0; i < weeks; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = currentDate;
                item.amount = amountPerWeek;
                item.description = 'Weekly Charge ' + (i + 1) + ' of ' + weeks;
                schedule.add(item);
                currentDate = currentDate.addDays(7);
            }
        }
        else if (frequency == 'BiWeekly') {
            Integer periods = 2; // Default 2 bi-weekly periods
            Decimal amountPerPeriod = totalAmount / periods;
            Date currentDate = startDate;
            
            for (Integer i = 0; i < periods; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = currentDate;
                item.amount = amountPerPeriod;
                item.description = 'Bi-Weekly Charge ' + (i + 1) + ' of ' + periods;
                schedule.add(item);
                currentDate = currentDate.addDays(14);
            }
        }
        else if (frequency == 'Monthly') {
            Integer months = 3; // Default 3 months
            Decimal amountPerMonth = totalAmount / months;
            Date currentDate = startDate;
            
            for (Integer i = 0; i < months; i++) {
                ChargeScheduleItem item = new ChargeScheduleItem();
                item.chargeDate = currentDate;
                item.amount = amountPerMonth;
                item.description = 'Monthly Charge ' + (i + 1) + ' of ' + months;
                schedule.add(item);
                currentDate = currentDate.addMonths(1);
            }
        }
        else if (frequency == 'Flat Recurring') {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = startDate;
            item.amount = totalAmount;
            item.description = 'Flat Recurring Charge';
            schedule.add(item);
        }
        
        return schedule;
    }
    
    private static List<ChargeScheduleItem> calculateVariableMonthlySchedule(
        String contractId,
        String preferredDayOfMonth
    ) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();

        if (String.isBlank(contractId) || String.isBlank(preferredDayOfMonth)) {
            return schedule;
        }

        Integer preferredDay = Integer.valueOf(preferredDayOfMonth);

        List<Contract> contracts = [
            SELECT Id, EndDate
            FROM Contract
            WHERE Id = :contractId
            LIMIT 1
        ];
        if (contracts.isEmpty() || contracts[0].EndDate == null) {
            return schedule;
        }
        Date contractEndDate = contracts[0].EndDate;

        List<ZVP_Order_Product_Summary__c> opsList = [
            SELECT
                Id,
                ZVP_Start_Date__c,
                ZVP_Total_Price__c,
                ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c,
                ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Contract__c = :contractId
                AND ZVP_Quantity__c > 0
                AND ZVP_Origin_Order_Product__r.ZVP_Discount_Promotion__c <> 'CCO'
                AND ZVP_Start_Date__c > TODAY
            ORDER BY ZVP_Start_Date__c ASC
        ];

        // Group OPS lines by bundle id; lines without a bundle id are treated as their own bundle
        Map<String, BundleInfo> bundles = new Map<String, BundleInfo>();
        for (ZVP_Order_Product_Summary__c ops : opsList) {
            String bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) {
                bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
            }
            if (String.isBlank(bundleId)) {
                bundleId = 'UNB-' + ops.Id;
            }

            BundleInfo bundle = bundles.get(bundleId);
            if (bundle == null) {
                bundle = new BundleInfo();
                bundle.earliestStartDate = ops.ZVP_Start_Date__c;
                bundle.totalAmount = 0;
                bundles.put(bundleId, bundle);
            }
            if (ops.ZVP_Start_Date__c != null && ops.ZVP_Start_Date__c < bundle.earliestStartDate) {
                bundle.earliestStartDate = ops.ZVP_Start_Date__c;
            }
            if (ops.ZVP_Total_Price__c != null) {
                bundle.totalAmount += ops.ZVP_Total_Price__c;
            }
        }

        // Build monthly charge dates from next future occurrence of preferred day through contract end
        List<Date> chargeDates = new List<Date>();
        Date today = Date.today();
        Integer curMonth = today.month();
        Integer curYear = today.year();
        Integer daysInCurMonth = Date.daysInMonth(curYear, curMonth);
        Date firstChargeDate = Date.newInstance(curYear, curMonth, Math.min(preferredDay, daysInCurMonth));
        if (firstChargeDate <= today) {
            Integer nextMonth = curMonth == 12 ? 1 : curMonth + 1;
            Integer nextYear = curMonth == 12 ? curYear + 1 : curYear;
            Integer daysInNextMonth = Date.daysInMonth(nextYear, nextMonth);
            firstChargeDate = Date.newInstance(nextYear, nextMonth, Math.min(preferredDay, daysInNextMonth));
        }

        Date cursor = firstChargeDate;
        while (cursor <= contractEndDate) {
            chargeDates.add(cursor);
            Integer nm = cursor.month() == 12 ? 1 : cursor.month() + 1;
            Integer ny = cursor.month() == 12 ? cursor.year() + 1 : cursor.year();
            Integer dim = Date.daysInMonth(ny, nm);
            cursor = Date.newInstance(ny, nm, Math.min(preferredDay, dim));
        }

        if (chargeDates.isEmpty()) {
            return schedule;
        }

        // Assign each bundle to a charge date using the 20-day rule
        Map<Date, Decimal> totalsByDate = new Map<Date, Decimal>();
        for (Date d : chargeDates) {
            totalsByDate.put(d, 0);
        }

        for (BundleInfo bundle : bundles.values()) {
            if (bundle.earliestStartDate == null || bundle.totalAmount == null || bundle.totalAmount == 0) {
                continue;
            }

            Date chargeBefore;
            Date chargeAfter;
            for (Date d : chargeDates) {
                if (d <= bundle.earliestStartDate) {
                    chargeBefore = d;
                } else {
                    chargeAfter = d;
                    break;
                }
            }

            Date assignedDate;
            if (chargeBefore != null) {
                Integer daysDiff = chargeBefore.daysBetween(bundle.earliestStartDate);
                if (daysDiff <= 20) {
                    assignedDate = chargeBefore;
                } else {
                    assignedDate = chargeAfter != null ? chargeAfter : chargeBefore;
                }
            } else {
                // Bundle starts before the first scheduled charge — bill on the first charge.
                assignedDate = chargeAfter;
            }

            if (assignedDate != null) {
                totalsByDate.put(assignedDate, totalsByDate.get(assignedDate) + bundle.totalAmount);
            }
        }

        // Emit only charge dates that received bundle amounts
        List<Date> nonZeroDates = new List<Date>();
        for (Date d : chargeDates) {
            Decimal amt = totalsByDate.get(d);
            if (amt != null && amt > 0) {
                nonZeroDates.add(d);
            }
        }
        Integer total = nonZeroDates.size();
        Integer idx = 1;
        for (Date d : nonZeroDates) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = d;
            item.amount = totalsByDate.get(d);
            item.description = 'Monthly Charge ' + idx + ' of ' + total;
            schedule.add(item);
            idx++;
        }

        return schedule;
    }

    private class BundleInfo {
        public Date earliestStartDate;
        public Decimal totalAmount;
    }

    private static List<ChargeScheduleItem> calculateVariableOrderBasedSchedule(String contractId) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();

        if (String.isBlank(contractId)) {
            return schedule;
        }

        List<ZVP_Order_Product_Summary__c> opsList = [
            SELECT
                Id,
                ZVP_Start_Date__c,
                ZVP_Total_Price__c,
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

        // Group lines by bundle id; per line charge date = start + offset days; earliest wins for the bundle
        Map<String, BundleInfo> bundles = new Map<String, BundleInfo>();
        for (ZVP_Order_Product_Summary__c ops : opsList) {
            if (ops.ZVP_Start_Date__c == null) {
                continue;
            }
            String bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Related_Bundle_Grouping_Id__c;
            if (String.isBlank(bundleId)) {
                bundleId = ops.ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
            }
            if (String.isBlank(bundleId)) {
                bundleId = 'UNB-' + ops.Id;
            }

            Decimal offsetDec = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Charge_Offset_Number_Days__c;
            Integer offsetDays = offsetDec != null ? Integer.valueOf(offsetDec) : 0;
            Date lineChargeDate = ops.ZVP_Start_Date__c.addDays(offsetDays);

            BundleInfo bundle = bundles.get(bundleId);
            if (bundle == null) {
                bundle = new BundleInfo();
                bundle.earliestStartDate = lineChargeDate;
                bundle.totalAmount = 0;
                bundles.put(bundleId, bundle);
            } else if (lineChargeDate < bundle.earliestStartDate) {
                bundle.earliestStartDate = lineChargeDate;
            }
            if (ops.ZVP_Total_Price__c != null) {
                bundle.totalAmount += ops.ZVP_Total_Price__c;
            }
        }

        // Combine bundles that resolve to the same charge date, then sort
        Map<Date, Decimal> totalsByDate = new Map<Date, Decimal>();
        for (BundleInfo bundle : bundles.values()) {
            if (bundle.earliestStartDate == null || bundle.totalAmount == null || bundle.totalAmount == 0) {
                continue;
            }
            Decimal existing = totalsByDate.get(bundle.earliestStartDate);
            totalsByDate.put(bundle.earliestStartDate, (existing == null ? 0 : existing) + bundle.totalAmount);
        }

        List<Date> sortedDates = new List<Date>(totalsByDate.keySet());
        sortedDates.sort();

        Integer idx = 1;
        Integer total = sortedDates.size();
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

    private static List<ChargeScheduleItem> calculateFlatRecurringSchedule(
        Decimal flatAmount,
        Integer flatNumberOfCharges,
        String flatFrequency,
        Date startDate,
        String flatPreferredBillingDayOfWeek,
        String flatPreferredDayOfMonth
    ) {
        List<ChargeScheduleItem> schedule = new List<ChargeScheduleItem>();
        Date currentDate = calculateNextBillingDate(startDate, flatFrequency, flatPreferredBillingDayOfWeek, flatPreferredDayOfMonth);
        
        for (Integer i = 0; i < flatNumberOfCharges; i++) {
            ChargeScheduleItem item = new ChargeScheduleItem();
            item.chargeDate = currentDate;
            item.amount = flatAmount;
            item.description = 'Charge ' + (i + 1) + ' of ' + flatNumberOfCharges + ' (' + flatFrequency.toLowerCase() + ')';
            schedule.add(item);
            
            // Calculate next date based on frequency
            if (flatFrequency == 'Weekly') {
                currentDate = currentDate.addDays(7);
                // Ensure it stays on the preferred day of week if specified
                if (flatPreferredBillingDayOfWeek != null && flatPreferredBillingDayOfWeek != '') {
                    Integer targetDayOfWeek = getDayOfWeekNumber(flatPreferredBillingDayOfWeek);
                    Integer currentDayOfWeek = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(currentDate), 7);
                    if (currentDayOfWeek != targetDayOfWeek) {
                        Integer daysToAdjust = Math.mod(targetDayOfWeek - currentDayOfWeek, 7);
                        currentDate = currentDate.addDays(daysToAdjust);
                    }
                }
            } else if (flatFrequency == 'BiWeekly') {
                currentDate = currentDate.addDays(14);
                // Ensure it stays on the preferred day of week if specified
                if (flatPreferredBillingDayOfWeek != null && flatPreferredBillingDayOfWeek != '') {
                    Integer targetDayOfWeek = getDayOfWeekNumber(flatPreferredBillingDayOfWeek);
                    Integer currentDayOfWeek = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(currentDate), 7);
                    if (currentDayOfWeek != targetDayOfWeek) {
                        Integer daysToAdjust = Math.mod(targetDayOfWeek - currentDayOfWeek, 7);
                        currentDate = currentDate.addDays(daysToAdjust);
                    }
                }
            } else if (flatFrequency == 'Monthly') {
                currentDate = currentDate.addMonths(1);
                // Adjust to preferred day of month if needed
                if (flatPreferredDayOfMonth != null && flatPreferredDayOfMonth != '') {
                    Integer preferredDay = Integer.valueOf(flatPreferredDayOfMonth);
                    Integer daysInMonth = Date.daysInMonth(currentDate.year(), currentDate.month());
                    Integer actualDay = Math.min(preferredDay, daysInMonth);
                    currentDate = Date.newInstance(currentDate.year(), currentDate.month(), actualDay);
                }
            }
        }
        
        return schedule;
    }
    
    private static Date calculateNextBillingDate(Date startDate, String frequency, String preferredDayOfWeek, String preferredDayOfMonth) {
        // Ensure startDate is tomorrow or later
        Date effectiveStartDate = startDate;
        if (effectiveStartDate <= Date.today()) {
            effectiveStartDate = Date.today().addDays(1);
        }
        
        Date nextDate = effectiveStartDate;
        Date tomorrow = Date.today().addDays(1);
        
        if (frequency == 'Weekly' || frequency == 'BiWeekly') {
            if (preferredDayOfWeek != null && preferredDayOfWeek != '') {
                Integer targetDayOfWeek = getDayOfWeekNumber(preferredDayOfWeek);
                // Find days until next occurrence of preferred day, starting from tomorrow
                Date searchDate = Date.today().addDays(1);
                for (Integer i = 0; i < 7; i++) {
                    Integer dow = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(searchDate.addDays(i)), 7);
                    if (dow == targetDayOfWeek) {
                        nextDate = searchDate.addDays(i);
                        break;
                    }
                }
            } else {
                nextDate = tomorrow;
            }
        } else if (frequency == 'Monthly') {
            if (preferredDayOfMonth != null && preferredDayOfMonth != '') {
                Integer preferredDay = Integer.valueOf(preferredDayOfMonth);
                Integer currentDay = effectiveStartDate.day();
                Integer currentMonth = effectiveStartDate.month();
                Integer currentYear = effectiveStartDate.year();
                
                if (currentDay < preferredDay) {
                    // This month (if we're before the preferred day)
                    Integer daysInMonth = Date.daysInMonth(currentYear, currentMonth);
                    nextDate = Date.newInstance(currentYear, currentMonth, Math.min(preferredDay, daysInMonth));
                } else {
                    // Next month (if we're on or after the preferred day)
                    Integer nextMonth = currentMonth == 12 ? 1 : currentMonth + 1;
                    Integer nextYear = currentMonth == 12 ? currentYear + 1 : currentYear;
                    Integer daysInNextMonth = Date.daysInMonth(nextYear, nextMonth);
                    nextDate = Date.newInstance(nextYear, nextMonth, Math.min(preferredDay, daysInNextMonth));
                }
                // Ensure it's in the future
                if (nextDate <= Date.today()) {
                    nextDate = nextDate.addMonths(1);
                    Integer daysInMonth = Date.daysInMonth(nextDate.year(), nextDate.month());
                    Integer actualDay = Math.min(preferredDay, daysInMonth);
                    nextDate = Date.newInstance(nextDate.year(), nextDate.month(), actualDay);
                }
            } else {
                // No preferred day selected, schedule same day next month from tomorrow
                nextDate = tomorrow.addMonths(1);
            }
        }
        
        return nextDate;
    }
    
    private static Integer getDayOfWeekNumber(String dayOfWeek) {
        Map<String, Integer> dayMap = new Map<String, Integer>{
            'Monday' => 0,
            'Tuesday' => 1,
            'Wednesday' => 2,
            'Thursday' => 3,
            'Friday' => 4,
            'Saturday' => 5,
            'Sunday' => 6
        };
        return dayMap.get(dayOfWeek);
    }
   /* 
    @AuraEnabled
    public static void sendPaymentRequestEmail(
        String paymentRequestId,
        String contactId,
        List<ChargeScheduleItem> scheduleItems
    ) {
        try {
            // Query Payment Request, Contact, and Account
            ChargentOrders__Payment_Request__c pr = [
                SELECT Id, Name, Account__c, Account__r.Name, 
                        ZVP_Franchise_Payment_Request_Notes__c
                FROM ChargentOrders__Payment_Request__c
                WHERE Id = :paymentRequestId
                LIMIT 1
            ];
            
            Contact contact = [
                SELECT Id, Email, Name, Account.Name
                FROM Contact
                WHERE Id = :contactId
                LIMIT 1
            ];
            
            // Build schedule summary
            String scheduleSummary = '';
            for (ChargeScheduleItem item : scheduleItems) {
                scheduleSummary += item.description + ' - $' + 
                    String.valueOf(item.amount.setScale(2)) + ' on ' + 
                    String.valueOf(item.chargeDate) + '\n';
            }
            
            // Create email message
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { contact.Email });
            mail.setSubject('Payment Request - ' + pr.Name);
            
            String emailBody = 'Hello ' + contact.Name + ',\n\n';
            emailBody += 'This is to confirm your payment request for account ' + pr.Account__r.Name + '.\n\n';
            emailBody += 'Charge Schedule:\n';
            emailBody += scheduleSummary + '\n';
            if (String.isNotBlank(pr.ZVP_Franchise_Payment_Request_Notes__c)) {
                emailBody += 'Notes: ' + pr.ZVP_Franchise_Payment_Request_Notes__c + '\n';
            }
            emailBody += '\nThank you.';
            
            mail.setPlainTextBody(emailBody); 
            
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        } catch (Exception e) {
            throw new AuraHandledException('Error sending email: ' + e.getMessage());
        }
    }
    */
    @AuraEnabled
    public static ChargentOrders__Payment_Request__c updatePaymentRequest(
        String recordId,
        String selectedContractId,
        String chargeType,
        String recurringType,
        String frequency,
        Decimal oneTimeAmount,
        Date oneTimePaymentDate,
        String internalNotes,
        String externalNotes,
        Boolean sendEmail,
        String contactId,
        String emailAddress,
        Decimal flatAmount,
        Integer flatNumberOfCharges,
        String preferredBillingDayOfWeek,
        String preferredBillingDayOfMonth, 
        String franchisePaymentRequestNotes
    ) {
        system.debug('Update payment request called with recordId: ' + recordId);
        try {
            ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();
            pr.Id = recordId;
            if (String.isNotBlank(selectedContractId)) {
                pr.ZVP_Contract__c = selectedContractId;
            }
            pr.ZVP_One_Time_Charge_Amount__c = chargeType.contains('One Time') ? oneTimeAmount : 0;
            pr.ZVP_Recurring_Charge_Amount__c = recurringType.contains('Flat') ? flatAmount : 0;
            pr.ZVP_Number_of_Payments__c = flatNumberOfCharges;
            pr.ChargentOrders__Notes__c = externalNotes;
            pr.ZVP_Internal_Notes__c = internalNotes;
            pr.ChargentOrders__Billing_Contact__c = contactId; 
            pr.ChargentOrders__Email_Address__c = emailAddress; 
            pr.ChargentOrders__Send_Payment_Request_Email__c = sendEmail;
            pr.ZVP_Franchise_Payment_Request_Notes__c = franchisePaymentRequestNotes;
            pr.ZVP_Frequency__c = frequency;
            pr.ZVP_Preferred_Billing_Date__c = preferredBillingDayOfMonth;
            pr.ZVP_Preferred_Billing_Day__c = preferredBillingDayOfWeek;
            pr.ZVP_Payment_Recurrence__c = chargeType;
            pr.ZVP_Recurring_Type__c = recurringType;
            pr.ZVP_One_Time_Requested_Date__c = oneTimePaymentDate;

            update pr;
            
            return [
                SELECT Id, ZVP_Request_Status__c, ZVP_Payment_Recurrence__c, ZVP_Recurring_Type__c,
                    ZVP_Frequency__c, ZVP_One_Time_Charge_Amount__c, ZVP_Recurring_Charge_Amount__c
                FROM ChargentOrders__Payment_Request__c
                WHERE Id = :recordId
                LIMIT 1
            ];

        } catch (Exception e) {
            throw new AuraHandledException('Error updating payment request: ' + e.getMessage());
        }
    }
    
    // Wrapper classes
    public class PaymentRequestData {
        @AuraEnabled public ChargentOrders__Payment_Request__c paymentRequest;
        @AuraEnabled public String contractId;
        @AuraEnabled public String accountId;
        @AuraEnabled public String franchisePaymentRequestNotes;
        @AuraEnabled public List<Contact> contacts;
    }
    
    public class OrderProductSummaryWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Decimal totalPrice;
        @AuraEnabled public String productCode;
        @AuraEnabled public Integer offsetDays;
        @AuraEnabled public String bundleGroupingId;
    }
    
    public class ChargeScheduleItem {
        @AuraEnabled public Date chargeDate;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public String description;
    }
}