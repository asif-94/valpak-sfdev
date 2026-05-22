/**
 * Created by akantipu on 8/6/2020.
 */

const sortData = (fieldname, direction, parseData) => {
        // serialize the data before calling sort function
        //let parseData = JSON.parse(JSON.stringify(this.compDetails));

        // Return the value stored in the field
        let keyValue = (a) => {
            return a[fieldname];
        };

        // cheking reverse direction
        let isReverse = direction === 'asc' ? 1: -1;

        // sorting data
        parseData.sort((x, y) => {
            x = keyValue(x) ? keyValue(x) : ''; // handling null values
            y = keyValue(y) ? keyValue(y) : '';

            // sorting values based on direction
            return isReverse * ((x > y) - (y > x));
        });

        // set the sorted data to data table data
        //this.compDetails = parseData;
        return parseData;

    };

const deepValue = (rec, fieldname ) => {
    var curr = rec;
    var retValue;
    var result = fieldname.split('.');
    result.forEach(function(val,index,array){
        retValue = curr[val];
        curr = retValue;
    });

    return retValue;
};

const groupBy = (objectArray, property) =>{
    return objectArray.reduce((acc, obj) => {
        const key = obj[property];
        if (!acc[key]) {
            acc[key] = [];
        }
        // Add object to list for given key's value
        acc[key].push(obj);
        return acc;
        }, {});
};



export { sortData, deepValue, groupBy };