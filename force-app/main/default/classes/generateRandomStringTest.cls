@isTest
public class generateRandomStringTest {
	@IsTest
    static void testRandomString() {
        String newStr = generateRandomString.generateRandomString(10);
        System.assertEquals(10, newStr.length());
    }
    
}