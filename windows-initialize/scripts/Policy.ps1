Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32;
using Microsoft.Win32.SafeHandles;
[ComImport,Guid("EA502723-A23D-11d1-A7D3-0000F87571E3"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IGpo {
 void New(); void OpenDSGPO(); void OpenLocalMachineGPO(uint flags); void OpenRemoteMachineGPO();
 void Save([MarshalAs(UnmanagedType.Bool)] bool machine,[MarshalAs(UnmanagedType.Bool)] bool add,ref Guid ext,ref Guid snap);
 void Delete(); void GetName(); void GetDisplayName(); void SetDisplayName(); void GetPath(); void GetDSPath(); void GetFileSysPath();
 void GetRegistryKey(uint part,out IntPtr handle);
}
public static class LocalUpdatePolicy {
 public static void Set(string file,bool undo){
 var obj=(IGpo)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("EA502722-A23D-11d1-A7D3-0000F87571E3")));
 obj.OpenLocalMachineGPO(1);
 IntPtr h; obj.GetRegistryKey(2,out h);
 using(var root=RegistryKey.FromHandle(new SafeRegistryHandle(h,true))){
 string path=@"Software\Policies\Microsoft\Windows\WindowsUpdate";
 using(var wu=root.CreateSubKey(path))
 using(var au=wu.CreateSubKey("AU")){
 string[] names={"SetDisableUXWUAccess","NoAutoUpdate"};
 RegistryKey[] keys={wu,au};
 if(!undo)System.IO.File.WriteAllLines(file,new string[]{Convert.ToString(wu.GetValue(names[0])),Convert.ToString(au.GetValue(names[1]))});
 string[] old=System.IO.File.ReadAllLines(file);
 for(int i=0;i<2;i++){
 if(undo && old[i]=="") keys[i].DeleteValue(names[i],false);
 else keys[i].SetValue(names[i],undo?Int32.Parse(old[i]):1,RegistryValueKind.DWord);
 }
 }}
 Guid ext=new Guid("35378EAC-683F-11D2-A89A-00C04FBBCFA2"),snap=new Guid("0F6B957D-509E-11D1-A7CC-0000F87571E3");
 obj.Save(true,true,ref ext,ref snap);
 }
}
"@
