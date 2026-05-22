({
    fireEvent : function(cmp,evt) {
        //var evt = $A.get("e.DynPro:myDynProPaginationEvent");
        //var evt = $A.get("e.DynPro:myDynProPaginationEvent");
        var cmpEvent = cmp.getEvent("vpDynProPaginationEvent");
        cmpEvent.setParams({
            "pageNo"   : cmp.get("v.currentPageNumber"),
            "dispSize" :    cmp.get("v.dispSize"),
            "tableName":  cmp.get("v.tableName")
        });
        cmpEvent.fire();
    }
})